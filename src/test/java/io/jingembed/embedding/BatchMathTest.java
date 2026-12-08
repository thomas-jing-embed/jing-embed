package io.jingembed.embedding;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.nio.FloatBuffer;
import java.util.List;

import org.junit.jupiter.api.Test;

public class BatchMathTest {

    @Test
    void padFillsWithPadValue() {
        long[][] m = BatchMath.pad(List.of(new long[]{7, 8}, new long[]{9}), 3, 1L);
        assertArrayEquals(new long[]{7, 8, 1}, m[0]);
        assertArrayEquals(new long[]{9, 1, 1}, m[1]);
    }

    @Test
    void padEmptySequences() {
        long[][] m = BatchMath.pad(List.of(new long[0]), 2, 0L);
        assertArrayEquals(new long[]{0, 0}, m[0]);
    }

    @Test
    void readPooledRowsReadsEachRow() {
        // [2, 3] : ligne 0 = [1,2,3], ligne 1 = [4,5,6]
        FloatBuffer buf = FloatBuffer.wrap(new float[]{1, 2, 3, 4, 5, 6});
        float[][] out = BatchMath.readPooledRows(buf, 2, 3);
        assertArrayEquals(new float[]{1, 2, 3}, out[0], 0f);
        assertArrayEquals(new float[]{4, 5, 6}, out[1], 0f);
    }

    @Test
    void readClsRowsReadsFirstTokenPerRow() {
        // [2, 3, 2] : ligne 0 = [1,2, 3,4, 5,6], ligne 1 = [7,8, 9,10, 11,12]
        FloatBuffer buf = FloatBuffer.wrap(new float[]{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12});
        float[][] out = BatchMath.readClsRows(buf, 2, 3, 2);
        assertArrayEquals(new float[]{1, 2}, out[0], 0f);
        assertArrayEquals(new float[]{7, 8}, out[1], 0f);
    }

    @Test
    void readPooledRowsRejectsTooSmallBuffer() {
        FloatBuffer buf = FloatBuffer.wrap(new float[]{1, 2, 3, 4, 5});
        assertThrows(IllegalStateException.class, () -> BatchMath.readPooledRows(buf, 2, 3));
    }

    @Test
    void readClsRowsRejectsTooSmallBuffer() {
        FloatBuffer buf = FloatBuffer.wrap(new float[]{1, 2, 3, 4, 5});
        assertThrows(IllegalStateException.class, () -> BatchMath.readClsRows(buf, 2, 3, 2));
    }
}
