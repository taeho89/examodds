<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  int examId = Access.toInt(request.getParameter("examId"), 0);
  MarketState.refreshExam(conn, examId);
  String examTitle = null;
  Timestamp examAt = null;
  PreparedStatement pe =
      conn.prepareStatement(
          "SELECT title, exam_at FROM exam WHERE exam_id=?");
  pe.setInt(1, examId);
  ResultSet re = pe.executeQuery();
  if (re.next()) {
    examTitle = re.getString(1);
    examAt = re.getTimestamp(2);
  }
  re.close();
  pe.close();
  if (examTitle == null) {
    conn.close();
    response.sendRedirect(
        ctx
            + "/course/home.jsp?courseId="
            + courseId
            + "&error=not_found");
    return;
  }
  String[] STATUSES = {"OPEN", "CLOSED", "PROPOSED", "DISPUTED", "SETTLED",
      "VOID"};
  String status = request.getParameter("status");
  boolean statusOk = false;
  for (String s : STATUSES) if (s.equals(status)) statusOk = true;
  if (!statusOk) status = "";
  String sort = request.getParameter("sort");
  if (!"part".equals(sort) && !"new".equals(sort)) sort = "close";
  List<Object> args = new ArrayList<>();
  args.add(examId);
  String where = "m.exam_id=? AND m.status <> 'HIDDEN'";
  // 숨김 시장은 목록에서 사라진다
  if (!status.isEmpty()) {
    where += " AND m.status=?";
    args.add(status);
  }
  List<Board.Row> rows = Board.load(conn, where, args, loginId);
  if ("part".equals(sort)) rows.sort((a, b) -> b.participants - a.participants);
  else if ("new".equals(sort)) {
    rows.sort((a, b) -> b.createdAt.compareTo(a.createdAt));
  }
  else rows.sort(Comparator.comparing((Board.Row r) -> r.closeAt));
  request.setAttribute("stats", Stats.compute(conn, courseId));
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="market.all" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<div class="pagehead">
  <div>
    <p class="kicker">
      <a href="<%= ctx %>/course/home.jsp?courseId=<%= courseId %>&examId=<%= examId %>"><fmt:message
          key="home.board" /></a>
    </p>
    <h1>
      <%= Validator.escapeHtml(examTitle) %>
      <span class="muted"><fmt:message key="market.all" /></span>
    </h1>
  </div>
  <a class="btn primary" href="create.jsp?examId=<%= examId %>"><fmt:message
      key="market.create" /></a>
</div>
<form method="get" action="list.jsp" class="toolbar">
  <input type="hidden" name="examId" value="<%= examId %>">
  <label><fmt:message key="market.status" />
    <select name="status" onchange="this.form.submit()">
      <option value=""><fmt:message key="filter.all" /></option>
      <% for (String s : STATUSES) { %>
        <option value="<%= s %>"
            <%= s.equals(status) ? "selected" : "" %>><%= Labels.msg(rb, "status." + s) %></option>
      <% } %>
    </select></label>
  <label><fmt:message key="home.sort" />
    <select name="sort" onchange="this.form.submit()">
      <option value="close"
          <%= "close".equals(sort) ? "selected" : "" %>><fmt:message
          key="home.sortClose" /></option>
      <option value="part"
          <%= "part".equals(sort) ? "selected" : "" %>><fmt:message
          key="home.sortPart" /></option>
      <option value="new"
          <%= "new".equals(sort) ? "selected" : "" %>><fmt:message
          key="home.sortNew" /></option>
    </select></label>
</form>
<% if (rows.isEmpty()) { %>
  <p class="empty"><fmt:message key="home.noMarket" /></p>
<% } else { %>
  <table class="tbl board">
    <thead>
      <tr>
        <th><fmt:message key="market.question" /></th>
        <th><fmt:message key="market.status" /></th>
        <th><fmt:message key="market.leader" /></th>
        <th class="r"><fmt:message key="market.participants" /></th>
        <th class="r"><fmt:message key="market.closeAt" /></th>
      </tr>
    </thead>
    <tbody>
      <%
        for (Board.Row r : rows) {
          int k = r.lead();
          int pct = Labels.pct(r.prob[k]);
      %>
        <tr>
          <td class="q">
            <a href="view.jsp?id=<%= r.id %>"><%= Validator.escapeHtml(r.question) %></a>
            <div class="sub">
              <span class="muted"><fmt:message key="market.type" />:
              <%= Labels.msg(rb, "type." + r.type) %></span>
              · <%= Validator.escapeHtml(r.creatorName) %>
              <jsp:include page="/inc/badge.jsp">
                <jsp:param name="mid" value="<%= r.creatorId %>" />
              </jsp:include>
            </div>
          </td>
          <td>
            <span class="tag s-<%= r.status %>"><%= Labels.msg(rb, "status." + r.status) %></span>
          </td>
          <td class="pred">
            <span class="lbl"><%= Labels.option(rb, r.options.get(k).getLabel()) %></span>
            <span class="num"><%= pct %>%</span>
          </td>
          <td class="r num"><%= r.participants %></td>
          <td class="r muted"><fmt:formatDate value="<%= r.closeAt %>"
              type="both" dateStyle="short" timeStyle="short" /></td>
        </tr>
      <% } %>
    </tbody>
  </table>
<% } %>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
