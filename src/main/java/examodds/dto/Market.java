package examodds.dto;

import java.sql.Timestamp;
import examodds.util.Validator;

/** 시장(문항) JavaBeans. 개설 폼은 setProperty "*" 로, 상세 화면은 getProperty 로 쓴다. */
public class Market {
    private int id;
    private int examId;
    private String creatorId;
    private String creatorName;
    private String type;
    private String question;
    private String condTarget;
    private String condRule;
    private String condEvidence;
    private String closeAt;          // 개설 폼 입력값 (yyyy-MM-ddTHH:mm)
    private Timestamp closeTime;     // DB 에서 읽은 마감 시각 (화면 표시용)
    private String status;
    private int resultOptionId;
    private int reportCount;

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }
    public int getExamId() { return examId; }
    public void setExamId(int examId) { this.examId = examId; }
    public String getCreatorId() { return creatorId; }
    public void setCreatorId(String creatorId) { this.creatorId = creatorId; }
    public String getCreatorName() { return creatorName; }
    public void setCreatorName(String creatorName) { this.creatorName = creatorName; }
    public String getType() { return type; }
    public void setType(String type) { this.type = type; }
    public String getQuestion() { return question; }
    public void setQuestion(String question) { this.question = question; }
    public String getCondTarget() { return condTarget; }
    public void setCondTarget(String condTarget) { this.condTarget = condTarget; }
    public String getCondRule() { return condRule; }
    public void setCondRule(String condRule) { this.condRule = condRule; }
    public String getCondEvidence() { return condEvidence; }
    public void setCondEvidence(String condEvidence) { this.condEvidence = condEvidence; }
    public String getCloseAt() { return closeAt; }
    public void setCloseAt(String closeAt) { this.closeAt = closeAt; }
    public Timestamp getCloseTime() { return closeTime; }
    public void setCloseTime(Timestamp closeTime) { this.closeTime = closeTime; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public int getResultOptionId() { return resultOptionId; }
    public void setResultOptionId(int resultOptionId) { this.resultOptionId = resultOptionId; }
    public int getReportCount() { return reportCount; }
    public void setReportCount(int reportCount) { this.reportCount = reportCount; }

    // jsp:getProperty 는 이스케이프를 하지 않으므로 화면용 getter 를 따로 둔다.
    public String getQuestionHtml() { return Validator.escapeHtml(question); }
    public String getCondTargetHtml() { return Validator.escapeHtml(condTarget); }
    public String getCondRuleHtml() { return Validator.escapeHtml(condRule); }
    public String getCondEvidenceHtml() { return Validator.escapeHtml(condEvidence); }
    public String getCreatorNameHtml() { return Validator.escapeHtml(creatorName); }
}
