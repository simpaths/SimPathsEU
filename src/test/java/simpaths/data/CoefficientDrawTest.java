package simpaths.data;

import microsim.data.MultiKeyCoefficientMap;
import microsim.statistics.regression.RegressionColumnNames;
import microsim.statistics.regression.RegressionUtils;
import org.apache.commons.math3.linear.SingularMatrixException;
import org.apache.commons.math3.random.MersenneTwister;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

/**
 * The scale-robust coefficient draw (Parameters.bootstrapScaleRobust / drawOnCorrelationScale), used when commons-math
 * rejects a positive-definite covariance matrix as singular because the coefficients' variances differ by many
 * orders of magnitude.
 */
public class CoefficientDrawTest {

    private static final String COEFFICIENT = RegressionColumnNames.COEFFICIENT.toString();
    private static final String[] REGRESSORS = {"x1", "x2", "x3", "x4"};
    private static final double[] BETA = {0.5, -1.0, 2.0, 3.0};
    private static final double[] SD = {1.e-8, 1.0, 1.e-2, 0.0};   // variances 1e-16, 1, 1e-4 and 0
    private static final double CORR_X2_X3 = 0.8;

    /** Coefficient map in the layout of the reg_*.xlsx sheets: REGRESSOR | COEFFICIENT | covariance columns. */
    private static MultiKeyCoefficientMap covarianceMap() {
        String[] values = new String[REGRESSORS.length + 1];
        values[0] = COEFFICIENT;
        System.arraycopy(REGRESSORS, 0, values, 1, REGRESSORS.length);
        MultiKeyCoefficientMap map = new MultiKeyCoefficientMap(new String[]{RegressionColumnNames.REGRESSOR.toString()}, values);
        for (int i = 0; i < REGRESSORS.length; i++) {
            // a whole row at once, as ExcelAssistant stores it (putValue(row, column, value) would replace the row)
            Object[] row = new Object[values.length];
            row[0] = BETA[i];
            for (int j = 0; j < REGRESSORS.length; j++) {
                double correlation = (i == j) ? 1.0 : (((i == 1 && j == 2) || (i == 2 && j == 1)) ? CORR_X2_X3 : 0.0);
                row[j + 1] = correlation * SD[i] * SD[j];
            }
            map.putValue(REGRESSORS[i], row);
        }
        return map;
    }

    @Test
    @DisplayName("commons-math rejects a covariance matrix whose variances span many orders of magnitude")
    public void standardDrawRejectsBadlyScaledCovariance() {
        // the smallest positive variance is 1e-16 of the largest, below commons-math's singularity threshold of 1e-12
        assertThrows(SingularMatrixException.class, () -> RegressionUtils.bootstrap(covarianceMap()));
    }

    @Test
    @DisplayName("The draw on the correlation scale reproduces the estimates' means, standard errors and correlations")
    public void correlationScaleDrawHasTheEstimatedDistribution() {
        MultiKeyCoefficientMap map = covarianceMap();
        MersenneTwister random = new MersenneTwister(1821);
        int draws = 20000;
        double[] sum = new double[REGRESSORS.length], sumSq = new double[REGRESSORS.length];
        double sumCross = 0.0;
        for (int d = 0; d < draws; d++) {
            MultiKeyCoefficientMap drawn = Parameters.drawOnCorrelationScale(map, random);
            double[] x = new double[REGRESSORS.length];
            for (int i = 0; i < REGRESSORS.length; i++) {
                x[i] = ((Number) drawn.getValue(REGRESSORS[i])).doubleValue() - BETA[i];  // deviation from the estimate
                sum[i] += x[i];
                sumSq[i] += x[i] * x[i];
            }
            sumCross += x[1] * x[2];
        }
        for (int i = 0; i < REGRESSORS.length; i++) {
            double meanDeviation = sum[i] / draws;
            double sd = Math.sqrt(Math.max(0.0, sumSq[i] / draws - meanDeviation * meanDeviation));
            assertEquals(0.0, meanDeviation, 5.0 * SD[i] / Math.sqrt(draws) + 1.e-12, "mean of " + REGRESSORS[i] + " minus its estimate");
            assertEquals(SD[i], sd, 0.03 * SD[i] + 1.e-20, "standard error of " + REGRESSORS[i]);
        }
        assertEquals(CORR_X2_X3, sumCross / draws / (SD[1] * SD[2]), 0.02, "correlation of x2 and x3");
    }

    @Test
    @DisplayName("A coefficient with zero variance keeps its estimate")
    public void zeroVarianceCoefficientKeepsItsEstimate() {
        MultiKeyCoefficientMap drawn = Parameters.drawOnCorrelationScale(covarianceMap(), new MersenneTwister(7));
        assertEquals(BETA[3], ((Number) drawn.getValue("x4")).doubleValue(), 0.0);
        assertArrayEquals(new String[]{COEFFICIENT}, drawn.getValuesNames());
    }
}
