package examodds.util;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/** 거래 기록을 처음부터 다시 계산해 선택지별 확률 추이를 만들고 SVG 문자열로 그린다 (별도 테이블 없음). */
public class Chart {

    private static final String[] COLORS = {"#c23b22", "#1f1d1a", "#6e685d", "#a9a08e", "#2d6a4f"};

    /** history.get(t)[i] = t번째 거래 직후 i번 선택지의 확률. 0번째는 거래 전(균등). */
    public static List<double[]> history(Connection conn, int marketId, int nOpts)
            throws SQLException {
        List<double[]> history = new ArrayList<>();
        int[] q = new int[nOpts];
        history.add(Lmsr.prices(q));

        // 거래한 선택지의 번호(sort_no 순서)와 수량을 거래 순서대로 읽는다
        String sql =
                "SELECT (SELECT COUNT(*) FROM market_option o"
                        + "         WHERE o.market_id = t.market_id AND o.sort_no < x.sort_no), t.shares "
                        + "FROM trade t JOIN market_option x ON x.option_id = t.option_id "
                        + "WHERE t.market_id = ? ORDER BY t.trade_id";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, marketId);
            ResultSet rs = ps.executeQuery();
            while (rs.next()) {
                q[rs.getInt(1)] += rs.getInt(2);
                history.add(Lmsr.prices(q));
            }
        }
        return history;
    }

    /** 시장 상세용 큰 그래프 */
    public static String big(List<double[]> history, List<String> names) {
        final int width = 760, height = 220;
        final int left = 38, right = 100, top = 12, bottom = 24;
        final int plotW = width - left - right, plotH = height - top - bottom;
        int points = history.size();
        StringBuilder svg = new StringBuilder();
        svg.append(String.format("<svg class=\"chart\" viewBox=\"0 0 %d %d\" role=\"img\">", width, height));

        // 가로 눈금선 100% ~ 0%
        for (int g = 0; g <= 4; g++) {
            double y = top + plotH * g / 4.0;
            svg.append(String.format(
                    "<line x1=\"%d\" x2=\"%d\" y1=\"%s\" y2=\"%s\" class=\"grid\"/>",
                    left, width - right, num(y), num(y)));
            svg.append(String.format(
                    "<text x=\"%d\" y=\"%s\" class=\"ax\" text-anchor=\"end\">%d%%</text>",
                    left - 6, num(y + 4), 100 - g * 25));
        }

        // 선택지마다 선 하나. 첫 번째 선택지가 맨 위에 보이도록 뒤에서부터 그린다
        for (int i = names.size() - 1; i >= 0; i--) {
            String color = COLORS[i % COLORS.length];
            StringBuilder pts = new StringBuilder();
            for (int t = 0; t < points; t++) {
                double x = left + plotW * (points == 1 ? 1 : t / (double) (points - 1));
                double y = top + plotH * (1 - history.get(t)[i]);
                pts.append(num(x)).append(',').append(num(y)).append(' ');
            }
            svg.append(String.format(
                    "<polyline fill=\"none\" stroke=\"%s\" stroke-width=\"%s\" "
                            + "stroke-linejoin=\"round\" points=\"%s\"/>",
                    color, i == 0 ? "2.5" : "1.8", pts));

            // 끝점과 라벨 (선택지 이름 + 현재 확률)
            double last = history.get(points - 1)[i];
            double labelY = top + plotH * (1 - last);
            svg.append(String.format(
                    "<circle cx=\"%d\" cy=\"%s\" r=\"3.5\" fill=\"%s\"/>",
                    width - right, num(labelY), color));
            svg.append(String.format(
                    "<text x=\"%d\" y=\"%s\" class=\"ax lb\" fill=\"%s\">%s %d%%</text>",
                    width - right + 9, num(labelY + 4), color,
                    Validator.escapeHtml(names.get(i)), Labels.pct(last)));
        }

        // 가로축: 거래 횟수
        svg.append(String.format("<text x=\"%d\" y=\"%d\" class=\"ax\">0</text>", left, height - 6));
        svg.append(String.format(
                "<text x=\"%d\" y=\"%d\" class=\"ax\" text-anchor=\"end\">%d</text>",
                width - right, height - 6, points - 1));
        return svg.append("</svg>").toString();
    }

    /** 확률표 행용 작은 추이선 (한 선택지). 변동이 작아도 보이도록 세로 범위를 데이터에 맞춰 확대한다. */
    public static String spark(List<double[]> history, int idx, boolean hot) {
        final int width = 96, height = 26;
        int points = history.size();

        double lo = 1, hi = 0;
        for (double[] v : history) {
            lo = Math.min(lo, v[idx]);
            hi = Math.max(hi, v[idx]);
        }
        double mid = (lo + hi) / 2;
        double half = Math.max((hi - lo) / 2, 0.08);

        StringBuilder pts = new StringBuilder();
        double lastX = 0, lastY = 0;
        for (int t = 0; t < points; t++) {
            lastX = 2 + (width - 6) * (points == 1 ? 1 : t / (double) (points - 1));
            double scaled = 0.5 + (history.get(t)[idx] - mid) / (2 * half);
            lastY = 2 + (height - 4) * (1 - scaled);
            pts.append(num(lastX)).append(',').append(num(lastY)).append(' ');
        }

        String color = hot ? "#c23b22" : "#1f1d1a";
        return String.format(
                "<svg class=\"spark\" viewBox=\"0 0 %d %d\" width=\"%d\" height=\"%d\">"
                        + "<polyline fill=\"none\" stroke=\"%s\" stroke-width=\"1.6\" points=\"%s\"/>"
                        + "<circle cx=\"%s\" cy=\"%s\" r=\"2.4\" fill=\"%s\"/></svg>",
                width, height, width, height, color, pts, num(lastX), num(lastY), color);
    }

    private static String num(double d) {
        return String.format(Locale.ROOT, "%.1f", d);
    }
}
