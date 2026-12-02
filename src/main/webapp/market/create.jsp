<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.time.*, java.time.format.DateTimeFormatter" %>
<%@ page import="examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  // 새 시장: ?examId=  /  수정: ?marketId= (참여가 0건인 개설자만)
  int editId = Access.toInt(request.getParameter("marketId"), 0);
  int examId = Access.toInt(request.getParameter("examId"), 0);
  boolean edit = editId > 0;
  String vType = "YESNO", vQuestion = "", vTarget = "", vRule = "", vEvid = "",
      vClose = "";
  if (edit) {
    PreparedStatement pm =
        conn.prepareStatement(
            "SELECT m.exam_id, m.creator_id, m.type, m.question, "
                + "m.cond_target, m.cond_rule, m.cond_evidence, "
                + "DATE_FORMAT(m.close_at,'%Y-%m-%dT%H:%i'), m.status, "
                + "(SELECT COUNT(*) FROM trade t WHERE "
                + "t.market_id=m.market_id) "
                + "FROM market m WHERE m.market_id=?");
    pm.setInt(1, editId);
    ResultSet rm = pm.executeQuery();
    if (!rm.next() || !loginId.equals(rm.getString(2))
        || !"OPEN".equals(rm.getString(9)) || rm.getInt(10) > 0) {
      rm.close();
      pm.close();
      conn.close();
      response.sendRedirect(
          ctx
              + "/market/view.jsp?id="
              + editId
              + "&error=has_trades");
      return;
    }
    examId = rm.getInt(1);
    vType = rm.getString(3);
    vQuestion = rm.getString(4);
    vTarget = rm.getString(5);
    vRule = rm.getString(6);
    vEvid = rm.getString(7);
    vClose = rm.getString(8);
    rm.close();
    pm.close();
  }
  String examTitle = null;
  Timestamp examAt = null;
  PreparedStatement pe =
      conn.prepareStatement(
          "SELECT title, exam_at, (exam_at > NOW()) FROM exam WHERE exam_id=?");
  pe.setInt(1, examId);
  ResultSet re = pe.executeQuery();
  boolean future = false;
  if (re.next()) {
    examTitle = re.getString(1);
    examAt = re.getTimestamp(2);
    future = re.getInt(3) == 1;
  }
  re.close();
  pe.close();
  if (examTitle == null || !future) {
    conn.close();
    response.sendRedirect(
        ctx
            + "/course/home.jsp?courseId="
            + courseId
            + "&error=exam_started");
    return;
  }
  // 마감 시각 입력 범위: 지금 + 1시간 ~ 시험 시작
  DateTimeFormatter dtf = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm");
  LocalDateTime now = LocalDateTime.now(ZoneId.of("Asia/Seoul"));
  String minClose = now.plusHours(1).format(dtf);
  String maxClose =
      examAt.toInstant(
          ).atZone(ZoneId.of("Asia/Seoul")).toLocalDateTime().format(dtf);
  // 내가 이 시험에 연 시장 수 (5개까지)
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT COUNT(*) FROM market WHERE exam_id=? AND creator_id=?");
  pc.setInt(1, examId);
  pc.setString(2, loginId);
  ResultSet rc = pc.executeQuery();
  rc.next();
  int myCount = rc.getInt(1);
  rc.close();
  pc.close();
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="market.create" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<p class="crumb">
  <a href="<%= ctx %>/course/home.jsp?courseId=<%= courseId %>&examId=<%= examId %>"><fmt:message
      key="home.board" /></a>
  /
  <a href="list.jsp?examId=<%= examId %>"><%= Validator.escapeHtml(examTitle) %></a>
</p>
<h1><fmt:message key='<%= edit ? "market.edit" : "market.create" %>' /></h1>
<p class="lead-sm"><fmt:message key="create.intro" /></p>
<form id="marketForm" action="create_process.jsp" method="post"
    onsubmit="return validateMarket(this)" novalidate class="stack">
  <input type="hidden" name="examId" value="<%= examId %>">
  <% if (edit) { %>
    <input type="hidden" name="marketId" value="<%= editId %>">
  <% } %>
  <fieldset>
    <legend><fmt:message key="market.type" /></legend>
    <% if (edit) { %>
      <p>
        <strong><%= Labels.msg(rb, "type." + vType) %></strong>
        <span class="muted">· <fmt:message key="create.typeFixed" /></span>
      </p>
      <input type="hidden" name="type" value="<%= vType %>">
    <% } else { %>
      <div class="radios">
        <label><input type="radio" name="type" value="YESNO" checked>
          <%= Labels.msg(rb, "type.YESNO") %>
          <small class="muted"><fmt:message key="create.typeYesnoHelp"
              /></small></label>
        <label><input type="radio" name="type" value="CHOICE">
          <%= Labels.msg(rb, "type.CHOICE") %>
          <small class="muted"><fmt:message key="create.typeChoiceHelp"
              /></small></label>
        <label><input type="radio" name="type" value="RANGE">
          <%= Labels.msg(rb, "type.RANGE") %>
          <small class="muted"><fmt:message key="create.typeRangeHelp"
              /></small></label>
      </div>
    <% } %>
  </fieldset>
  <label class="field"><span><fmt:message key="market.question" /></span>
    <input type="text" name="question" maxlength="100"
        value="<%= Validator.escapeHtml(vQuestion) %>" placeholder="<fmt:message
        key='create.questionHint' />">
    <small><fmt:message key="create.questionHelp" /></small></label>
  <% if (!edit) { %>
    <div id="areaChoice" class="subform" hidden>
      <span class="subform-title"><fmt:message key="create.optionsTitle"
          /></span>
      <div id="optionList">
        <input type="text" name="option" maxlength="50"
            placeholder="<fmt:message key='create.optionHint' />">
        <input type="text" name="option" maxlength="50"
            placeholder="<fmt:message key='create.optionHint' />">
      </div>
      <button type="button" class="btn small" id="addOption"><fmt:message
          key="create.addOption" /></button>
      <small><fmt:message key="create.optionsHelp" /></small>
    </div>
    <div id="areaRange" class="subform" hidden>
      <label class="field sm"><span><fmt:message key="create.threshold"
          /></span>
        <input type="number" name="threshold" min="1" max="200" step="1"
            value="30"></label>
      <label class="field sm"><span><fmt:message key="create.unit" /></span>
        <select name="unit">
          <option value="점"><fmt:message key="create.unitPoint" /></option>
          <option value="개"><fmt:message key="create.unitCount" /></option>
          <option value="문항"><fmt:message key="create.unitItem" /></option>
        </select></label>
      <small><fmt:message key="create.rangeHelp" /></small>
    </div>
  <% } %>
  <fieldset>
    <legend><fmt:message key="market.template" /></legend>
    <p class="help"><fmt:message key="create.templateHelp" /></p>
    <label class="field"><span><fmt:message key="market.condTarget" /></span>
      <input type="text" name="condTarget" maxlength="100"
          value="<%= Validator.escapeHtml(vTarget) %>" placeholder="<fmt:message
          key='create.targetHint' />"></label>
    <label class="field"><span><fmt:message key="market.condRule" /></span>
      <textarea name="condRule" rows="3" maxlength="200"
          placeholder="<fmt:message key='create.ruleHint' />"><%= Validator.escapeHtml(vRule) %></textarea>
    </label>
    <label class="field"><span><fmt:message key="market.condEvidence" /></span>
      <input type="text" name="condEvidence" maxlength="100"
          value="<%= Validator.escapeHtml(vEvid) %>" placeholder="<fmt:message
          key='create.evidenceHint' />"></label>
  </fieldset>
  <label class="field sm"><span><fmt:message key="market.closeAt" /></span>
    <input type="datetime-local" name="closeAt" value="<%= vClose %>"
        min="<%= minClose %>" max="<%= maxClose %>">
    <small><fmt:message key="create.closeHelp"><fmt:param><fmt:formatDate
        value="<%= examAt %>" type="both" dateStyle="medium" timeStyle="short"
        /></fmt:param></fmt:message></small></label>
  <div class="actions">
    <button type="submit" class="btn primary"><fmt:message
        key='<%= edit ? "market.save" : "market.open" %>' /></button>
    <span class="muted"><fmt:message key="create.limit"><fmt:param
        value="<%= myCount %>" /></fmt:message></span>
  </div>
</form>
<script>

  const MSG = {
    type: "<fmt:message key='valid.type' />",
    question: "<fmt:message key='valid.question' />",
    template: "<fmt:message key='valid.template' />",
    options: "<fmt:message key='valid.options' />",
    threshold: "<fmt:message key='valid.threshold' />",
    closeAt: "<fmt:message key='valid.closeAt' />",
    other: "<fmt:message key='option.ETC' />"
  };
  // 마감 시각 규칙을 JS 에서도 검사하기 위한 값 (서버가 다시 검사한다)
  const CLOSE_MIN = "<%= minClose %>", CLOSE_MAX = "<%= maxClose %>";

</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
