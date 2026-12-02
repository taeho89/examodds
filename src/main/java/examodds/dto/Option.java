package examodds.dto;

/** 시장 선택지. label 은 YES/NO/ETC/GTE:30 같은 코드값이거나 학생이 입력한 문구다. */
public class Option {
    private int id;
    private int marketId;
    private String label;
    private int q;          // 지금까지 팔린 주식 수 (LMSR 입력값)
    private int sortNo;

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }
    public int getMarketId() { return marketId; }
    public void setMarketId(int marketId) { this.marketId = marketId; }
    public String getLabel() { return label; }
    public void setLabel(String label) { this.label = label; }
    public int getQ() { return q; }
    public void setQ(int q) { this.q = q; }
    public int getSortNo() { return sortNo; }
    public void setSortNo(int sortNo) { this.sortNo = sortNo; }

    /** 번역 대상 코드값인지 (YES, NO, ETC, GTE:n, LT:n) */
    public boolean isCode() { return examodds.util.Validator.isOptionCode(label); }
}
