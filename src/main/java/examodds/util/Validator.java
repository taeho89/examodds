package examodds.util;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.regex.Pattern;

/** 서버 측 유효성 검사. 클라이언트(validation.js)와 같은 규칙이며 실제 방어선은 여기다. */
public final class Validator {
    private static final Pattern ID = Pattern.compile("^[a-z][a-z0-9]{3,11}$");
    private static final Pattern PW = Pattern.compile("^(?=.*[A-Za-z])(?=.*\\d).{8,20}$");
    private static final Pattern NAME = Pattern.compile("^[가-힣a-zA-Z ]{2,30}$");
    private static final Pattern EMAIL = Pattern.compile("^[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+$");
    private static final Pattern INVITE = Pattern.compile("^[A-Z0-9]{6}$");
    private static final Pattern DIGITS = Pattern.compile("^\\d+$");
    private static final Pattern CODE = Pattern.compile("^(YES|NO|ETC|GTE:\\d{1,3}|LT:\\d{1,3})$");

    private Validator() {}

    private static boolean ok(Pattern p, String s) { return s != null && p.matcher(s).matches(); }
    private static int len(String s) { return s == null ? 0 : s.trim().length(); }

    public static boolean id(String s) { return ok(ID, s); }
    public static boolean password(String s) { return ok(PW, s); }
    public static boolean name(String s) { return ok(NAME, s); }
    public static boolean email(String s) { return ok(EMAIL, s); }
    public static boolean inviteCode(String s) { return ok(INVITE, s); }

    public static boolean question(String s) { int n = len(s); return n >= 10 && n <= 100; }

    /** 판정 템플릿 3칸: 모두 필수, 대상·근거 100자, 조건 200자 이하 */
    public static boolean template(String target, String rule, String evidence) {
        return len(target) >= 1 && len(target) <= 100
            && len(rule) >= 1 && len(rule) <= 200
            && len(evidence) >= 1 && len(evidence) <= 100;
    }

    public static boolean type(String s) {
        return "YESNO".equals(s) || "CHOICE".equals(s) || "RANGE".equals(s);
    }

    /** CHOICE 선택지: 2~5개, 각 1~50자, 중복 없음, "기타"/Other 금지 */
    public static boolean options(List<String> opts) {
        if (opts == null || opts.size() < 2 || opts.size() > 5) return false;
        Set<String> seen = new HashSet<>();
        for (String o : opts) {
            String t = o == null ? "" : o.trim();
            if (t.length() < 1 || t.length() > 50) return false;
            String low = t.toLowerCase();
            if (low.equals("기타") || low.equals("other") || low.equals("etc")) return false;
            if (!seen.add(low)) return false;
        }
        return true;
    }

    public static boolean threshold(String s) {
        if (!ok(DIGITS, s) || s.length() > 4) return false;
        int n = Integer.parseInt(s);
        return n >= 1 && n <= 200;
    }

    public static boolean shares(String s) {
        if (!ok(DIGITS, s) || s.length() > 3) return false;
        int n = Integer.parseInt(s);
        return n >= 1 && n <= 50;
    }

    public static boolean memo(String s) { return s == null || s.trim().length() <= 100; }
    public static boolean note(String s) { return s == null || s.trim().length() <= 200; }

    public static boolean disputeReason(String s) { int n = len(s); return n >= 10 && n <= 200; }

    /** 마감 시각: now + 1시간 이후, 시험 시작 이전 */
    public static boolean closeAt(LocalDateTime close, LocalDateTime examAt, LocalDateTime now) {
        return close != null && !close.isBefore(now.plusHours(1)) && close.isBefore(examAt);
    }

    public static boolean isOptionCode(String label) { return ok(CODE, label); }

    public static boolean evidenceExt(String filename) {
        if (filename == null) return false;
        String f = filename.toLowerCase();
        return f.endsWith(".jpg") || f.endsWith(".jpeg") || f.endsWith(".png");
    }

    /** 사용자 입력을 화면에 낼 때 반드시 거친다 */
    public static String escapeHtml(String s) {
        if (s == null) return "";
        StringBuilder sb = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&': sb.append("&amp;"); break;
                case '<': sb.append("&lt;"); break;
                case '>': sb.append("&gt;"); break;
                case '"': sb.append("&quot;"); break;
                case '\'': sb.append("&#39;"); break;
                default: sb.append(c);
            }
        }
        return sb.toString();
    }
}
