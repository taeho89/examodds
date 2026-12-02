<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*, examodds.dto.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  int marketId = Access.toInt(request.getParameter("id"), 0);
  MarketState.refresh(conn, marketId);
  String question = null, status = null;
  boolean past = false;
  PreparedStatement pm =
      conn.prepareStatement(
          "SELECT m.question, m.status, (e.exam_at <= NOW()) FROM market m "
              + "JOIN exam e ON e.exam_id=m.exam_id WHERE m.market_id=?");
  pm.setInt(1, marketId);
  ResultSet rm = pm.executeQuery();
  if (rm.next()) {
    question = rm.getString(1);
    status = rm.getString(2);
    past = rm.getInt(3) == 1;
  }
  rm.close();
  pm.close();
  if (question == null) {
    conn.close();
    response.sendRedirect(
        ctx
            + "/course/home.jsp?courseId="
            + courseId
            + "&error=not_found");
    return;
  }
  // 시장이 CLOSED 이고 시험이 시작된 뒤에만 제안할 수 있다
  if (!"CLOSED".equals(status) || !past) {
    conn.close();
    response.sendRedirect(
        ctx
            + "/market/view.jsp?id="
            + marketId
            + "&error="
            + (past ? "already_proposed" : "too_early"));
    return;
  }
  List<Option> opts = new ArrayList<>();
  PreparedStatement po =
      conn.prepareStatement(
          "SELECT option_id, label FROM market_option WHERE market_id=? "
              + "ORDER BY sort_no");
  po.setInt(1, marketId);
  ResultSet ro = po.executeQuery();
  while (ro.next()) {
    Option o = new Option();
    o.setId(ro.getInt(1));
    o.setLabel(ro.getString(2));
    opts.add(o);
  }
  ro.close();
  po.close();
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="resolve.propose" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<p class="crumb">
  <a href="view.jsp?id=<%= marketId %>"><fmt:message key="market.detail" /></a>
</p>
<h1><fmt:message key="resolve.propose" /></h1>
<p class="lead-sm"><%= Validator.escapeHtml(question) %></p>
<form id="resolveForm" action="resolve_process.jsp" method="post"
    enctype="multipart/form-data" onsubmit="return validateResolve(this)"
    class="stack narrow-left">
  <input type="hidden" name="marketId" value="<%= marketId %>">
  <fieldset>
    <legend><fmt:message key="resolve.pickResult" /></legend>
    <div class="radios">
      <% for (int i = 0; i < opts.size(); i++) { %>
        <label><input type="radio" name="optionId"
            value="<%= opts.get(i).getId() %>">
          <%= Labels.option(rb, opts.get(i).getLabel()) %></label>
      <% } %>
    </div>
  </fieldset>
  <label class="field"><span><fmt:message key="resolve.evidenceFile" /></span>
    <input type="file" name="evidence"
        accept=".jpg,.jpeg,.png,image/jpeg,image/png">
    <small><fmt:message key="resolve.evidenceHelp" /></small></label>
  <label class="field"><span><fmt:message key="resolve.note" /></span>
    <textarea name="note" rows="3" maxlength="200"></textarea>
  </label>
  <div class="actions">
    <button type="submit" class="btn primary"><fmt:message key="resolve.submit"
        /></button>
    <span class="muted"><fmt:message key="resolve.submitHelp" /></span>
  </div>
</form>
<script>

  const MSG = {
    option: "<fmt:message key='valid.option' />",
    evidence: "<fmt:message key='valid.evidence' />",
    fileTooLarge: "<fmt:message key='error.file_too_large' />",
    note: "<fmt:message key='valid.note' />"
  };

</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
