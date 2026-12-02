package examodds.util;

import java.text.MessageFormat;
import java.util.ResourceBundle;

/** 스크립틀릿 루프 안에서 번들 문구를 꺼내는 보조 (EL 은 스크립틀릿 지역변수를 보지 못한다). */
public final class Labels {
    private Labels() {}

    /**
     * 언어별 번들. JVM 기본 로케일이 en 이면 ko 요청이 message_en 으로 폴백되므로,
     * 폴백 없이 요청한 언어(없으면 기본 message.properties = 한국어)만 찾는다.
     */
    public static ResourceBundle bundle(String lang) {
        return ResourceBundle.getBundle("bundle.message",
            new java.util.Locale("en".equals(lang) ? "en" : "ko"),
            ResourceBundle.Control.getNoFallbackControl(ResourceBundle.Control.FORMAT_PROPERTIES));
    }

    public static String msg(ResourceBundle rb, String key) {
        return rb.containsKey(key) ? rb.getString(key) : key;
    }

    public static String msg(ResourceBundle rb, String key, Object... args) {
        return MessageFormat.format(msg(rb, key), args);
    }

    /**
     * 선택지 표시. YES/NO/ETC/GTE:30/LT:30 같은 코드값은 번역하고,
     * 학생이 직접 입력한 선택지는 번역 없이 이스케이프만 한다.
     */
    public static String option(ResourceBundle rb, String label) {
        if (!Validator.isOptionCode(label)) return Validator.escapeHtml(label);
        int i = label.indexOf(':');
        if (i < 0) return msg(rb, "option." + label);
        return msg(rb, "option." + label.substring(0, i), label.substring(i + 1));
    }

    /** 마감까지 남은 시간 ("3일 4시간 남음"). 이미 지났으면 빈 문자열. */
    public static String remaining(ResourceBundle rb, java.sql.Timestamp t) {
        if (t == null) return "";
        long min = (t.getTime() - System.currentTimeMillis()) / 60000;
        if (min <= 0) return "";
        long d = min / 1440, h = (min % 1440) / 60, m = min % 60;
        if (d > 0) return msg(rb, "time.leftDH", d, h);
        if (h > 0) return msg(rb, "time.leftHM", h, m);
        return msg(rb, "time.leftM", m);
    }

    public static int pct(double p) { return (int) Math.round(p * 100); }
}
