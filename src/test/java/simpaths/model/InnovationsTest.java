package simpaths.model;

import org.junit.jupiter.api.Test;

import java.util.Random;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class InnovationsTest {

    @Test
    void seedFromDrawRecoversThe53BitsOfTheDraw() {
        assertEquals(0L, Innovations.seedFromDraw(0.0));
        long max = (1L << 53) - 1;
        assertEquals(max, Innovations.seedFromDraw(max * 0x1.0p-53));
        assertEquals(123_456_789_012_345L, Innovations.seedFromDraw(123_456_789_012_345L * 0x1.0p-53));
    }

    @Test
    void seedsFromDrawsAreNotLimitedTo100000Values() {
        Random random = new Random(1821);
        boolean above100000 = false;
        for (int ii = 0; ii < 1000; ii++) {
            long seed = Innovations.seedFromDraw(random.nextDouble());
            assertTrue(seed >= 0 && seed < (1L << 53));
            above100000 |= seed >= 100_000;
        }
        assertTrue(above100000);
    }
}
