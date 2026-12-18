package simpaths.model;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.mockito.Mockito;
import simpaths.data.Parameters;
import simpaths.model.enums.Labour;
import simpaths.model.enums.Region;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/**
 * IT's Couples labour-supply sheet has a North and a South_Islands term for each alternative k other than 0, where
 * k = 10 x male band + female band (asclogit casevars, base alternative 0). In every alternative, exactly the term
 * of that alternative must be 1, and only in its own regions; Centre (ITI) is the base.
 */
class ItCouplesRegionTermsTest {

    private static final Labour[] BANDS = {Labour.ZERO, Labour.CATEGORY_IT_1, Labour.CATEGORY_IT_2,
            Labour.CATEGORY_IT_3, Labour.CATEGORY_IT_4};

    private String savedCountry;

    @BeforeEach
    void setUp() {
        savedCountry = Parameters.COUNTRY_STRING;
        Parameters.COUNTRY_STRING = "IT";
    }

    @AfterEach
    void tearDown() {
        Parameters.COUNTRY_STRING = savedCountry;
    }

    @ParameterizedTest
    @EnumSource(value = Region.class, names = {"ITC", "ITF", "ITG", "ITH", "ITI"})
    void onlyTheChosenAlternativesTermIsOn(Region region) {
        String prefix = switch (region) {
            case ITC, ITH -> "North_";
            case ITF, ITG -> "South_Islands_";
            default -> null;    // Centre: no term
        };

        for (int m = 0; m < BANDS.length; m++) {
            for (int f = 0; f < BANDS.length; f++) {
                BenefitUnit couple = couple(region, BANDS[m], BANDS[f]);
                int k = 10 * m + f;

                List<String> on = new ArrayList<>();
                for (BenefitUnit.Regressors regressor : regionTerms()) {
                    if (couple.getDoubleValue(regressor) != 0.) on.add(regressor.name());
                }

                List<String> expected = (prefix == null || k == 0) ? List.of() : List.of(prefix + k);
                assertEquals(expected, on, "region " + region + ", male band " + m + ", female band " + f);
            }
        }
    }

    private static List<BenefitUnit.Regressors> regionTerms() {
        List<BenefitUnit.Regressors> terms = new ArrayList<>();
        for (int m = 0; m < BANDS.length; m++) {
            for (int f = 0; f < BANDS.length; f++) {
                int k = 10 * m + f;
                if (k == 0) continue;
                terms.add(BenefitUnit.Regressors.valueOf("North_" + k));
                terms.add(BenefitUnit.Regressors.valueOf("South_Islands_" + k));
            }
        }
        return terms;
    }

    private static BenefitUnit couple(Region region, Labour male, Labour female) {
        Person man = mock(Person.class);
        when(man.getLabourSupplyWeekly()).thenReturn(male);
        Person woman = mock(Person.class);
        when(woman.getLabourSupplyWeekly()).thenReturn(female);

        BenefitUnit couple = mock(BenefitUnit.class, Mockito.CALLS_REAL_METHODS);
        Mockito.doReturn(region).when(couple).getRegion();
        Mockito.doReturn(man).when(couple).getMale();
        Mockito.doReturn(woman).when(couple).getFemale();
        return couple;
    }
}
