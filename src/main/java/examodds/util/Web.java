package examodds.util;

import java.io.IOException;
import java.net.URLEncoder;
import java.sql.Connection;
import jakarta.servlet.http.HttpServletResponse;

/** *_process.jsp 에서 쓰는 이동 보조. 연결을 닫고 sendRedirect 한다. */
public final class Web {
    private Web() {}

    public static void go(Connection conn, HttpServletResponse res, String url) throws IOException {
        if (conn != null) { try { conn.close(); } catch (Exception ignore) {} }
        res.sendRedirect(url);
    }

    /** url 에 error=코드 를 붙인다. 이미 ? 가 있으면 & 로 잇는다. */
    public static String withParam(String url, String key, String value) {
        String separator = url.contains("?") ? "&" : "?";
        String encoded = URLEncoder.encode(value, java.nio.charset.StandardCharsets.UTF_8);
        return url + separator + key + "=" + encoded;
    }
}
