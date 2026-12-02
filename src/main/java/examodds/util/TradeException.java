package examodds.util;

/** 거래·정산 규칙 위반. code 는 error.* 번들 키와 같다. */
public class TradeException extends RuntimeException {
    private final String code;
    public TradeException(String code) { super(code); this.code = code; }
    public String getCode() { return code; }
}
