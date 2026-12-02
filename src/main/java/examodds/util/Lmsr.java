package examodds.util;

/** LMSR(로그 시장 점수 규칙) 가격 계산. 설계서 3장. */
public final class Lmsr {
    public static final double B = 30.0;
    public static final int UNIT = 100;           // 1주 = 정답 시 100P

    private Lmsr() {}

    // 오버플로를 막는 log-sum-exp
    private static double logSumExp(int[] q) {
        double max = Double.NEGATIVE_INFINITY;
        for (int x : q) max = Math.max(max, x / B);
        double sum = 0;
        for (int x : q) sum += Math.exp(x / B - max);
        return max + Math.log(sum);
    }

    public static double cost(int[] q) { return UNIT * B * logSumExp(q); }

    public static double[] prices(int[] q) {
        double lse = logSumExp(q);
        double[] p = new double[q.length];
        for (int i = 0; i < q.length; i++) p[i] = Math.exp(q[i] / B - lse);
        return p;
    }

    /** 선택지 k를 shares주 살 때 필요한 포인트 (올림). 부동소수 오차로 정수 경계가 흔들리지 않게 1e-9를 뺀다. */
    public static long costToBuy(int[] q, int k, int shares) {
        int[] after = q.clone();
        after[k] += shares;
        return (long) Math.ceil(cost(after) - cost(q) - 1e-9);
    }

    /** 검증용: 설계서 3장 수치 예 */
    public static void main(String[] args) {
        int[] yn = {0, 0};
        System.out.printf("YESNO 예 10주: %.1f -> %dP, 확률 %.1f%%%n",
            cost(new int[]{10, 0}) - cost(yn), costToBuy(yn, 0, 10), prices(new int[]{10, 0})[0] * 100);
        int[] a = {10, 0};
        System.out.printf("추가 10주: %.1f -> %dP, 확률 %.1f%%%n",
            cost(new int[]{20, 0}) - cost(a), costToBuy(a, 0, 10), prices(new int[]{20, 0})[0] * 100);
        int[] f = {0, 0, 0, 0, 0};
        System.out.printf("5지선다 10주: %.1f -> %dP, 확률 %.1f%%%n",
            cost(new int[]{10, 0, 0, 0, 0}) - cost(f), costToBuy(f, 0, 10), prices(new int[]{10, 0, 0, 0, 0})[0] * 100);
        System.out.printf("q=[8,4] 예 5주: %dP, 확률 %.1f%% -> %.1f%%%n", costToBuy(new int[]{8, 4}, 0, 5),
            prices(new int[]{8, 4})[0] * 100, prices(new int[]{13, 4})[0] * 100);
        System.out.printf("최대손실 YN %.0f, 5지 %.0f%n", 100 * B * Math.log(2), 100 * B * Math.log(5));
    }
}
