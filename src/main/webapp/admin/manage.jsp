<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*, examodds.dto.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
  // 관리자 화면도 열 때 시각에 따른 상태 전환을 먼저 적용한다
  List<Object[]> courses = new ArrayList<>();
  // {id, name, semester, code, members}
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT c.course_id, c.name, c.semester, c.invite_code, (SELECT "
              + "COUNT(*) FROM enrollment e WHERE e.course_id=c.course_id) "
              + "FROM course c ORDER BY c.course_id");
  ResultSet rc = pc.executeQuery();
  while (rc.next()) {
    courses.add(
        new Object[]{rc.getInt(1), rc.getString(2), rc.getString(3),
            rc.getString(4), rc.getInt(5)});
  }
  rc.close();
  pc.close();
  for (Object[] c : courses) MarketState.refreshCourse(conn, (Integer) c[0]);
  List<Object[]> exams = new ArrayList<>();
  // {id, courseName, title, examAt, localValue}
  PreparedStatement px =
      conn.prepareStatement(
          "SELECT x.exam_id, c.name, x.title, x.exam_at, "
              + "DATE_FORMAT(x.exam_at,'%Y-%m-%dT%H:%i') FROM exam x JOIN "
              + "course c ON c.course_id=x.course_id ORDER BY c.course_id, "
              + "x.exam_at");
  ResultSet rx = px.executeQuery();
  while (rx.next()) {
    exams.add(
        new Object[]{rx.getInt(1), rx.getString(2), rx.getString(3),
            rx.getTimestamp(4), rx.getString(5)});
  }
  rx.close();
  px.close();
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.admin" />
  <jsp:param name="nav" value="admin" />
</jsp:include>
<h1><fmt:message key="menu.admin" /></h1>
<section class="block">
  <h2><fmt:message key="admin.courses" /></h2>
  <table class="tbl">
    <thead>
      <tr>
        <th><fmt:message key="course.name" /></th>
        <th><fmt:message key="course.semester" /></th>
        <th><fmt:message key="course.inviteCode" /></th>
        <th class="r"><fmt:message key="course.members" /></th>
      </tr>
    </thead>
    <tbody>
      <% for (Object[] c : courses) { %>
        <tr>
          <td><%= Validator.escapeHtml((String) c[1]) %></td>
          <td><%= c[2] %></td>
          <td class="num code"><%= c[3] %></td>
          <td class="r num"><%= c[4] %></td>
        </tr>
      <% } %>
    </tbody>
  </table>
  <form action="course_process.jsp" method="post" class="inline-form">
    <label class="field"><span><fmt:message key="course.name" /></span><input
        type="text" name="name" maxlength="60" required></label>
    <label class="field sm"><span><fmt:message key="course.semester"
        /></span><input type="text" name="semester" maxlength="10"
        placeholder="2026-2" required></label>
    <button type="submit" class="btn primary"><fmt:message
        key="admin.createCourse" /></button>
  </form>
  <p class="hint"><fmt:message key="admin.codeHelp" /></p>
</section>
<section class="block">
  <h2><fmt:message key="admin.exams" /></h2>
  <table class="tbl">
    <thead>
      <tr>
        <th><fmt:message key="course.name" /></th>
        <th><fmt:message key="exam.title" /></th>
        <th><fmt:message key="exam.at" /></th>
        <th></th>
      </tr>
    </thead>
    <tbody>
      <% for (Object[] x : exams) { %>
        <tr>
          <td><%= Validator.escapeHtml((String) x[1]) %></td>
          <td><%= Validator.escapeHtml((String) x[2]) %></td>
          <td colspan="2">
            <form action="exam_process.jsp" method="post" class="inline">
              <input type="hidden" name="action" value="update"><input
                  type="hidden" name="examId" value="<%= x[0] %>">
              <input type="datetime-local" name="examAt" value="<%= x[4] %>"
                  required>
              <button type="submit" class="btn small"><fmt:message
                  key="admin.changeTime" /></button>
            </form>
          </td>
        </tr>
      <% } %>
    </tbody>
  </table>
  <form action="exam_process.jsp" method="post" class="inline-form">
    <input type="hidden" name="action" value="create">
    <label class="field"><span><fmt:message key="course.name" /></span>
      <select name="courseId">
        <% for (Object[] c : courses) { %>
          <option value="<%= c[0] %>"><%= Validator.escapeHtml((String) c[1]) %></option>
        <% } %>
      </select></label>
    <label class="field"><span><fmt:message key="exam.title" /></span><input
        type="text" name="title" maxlength="60" required></label>
    <label class="field"><span><fmt:message key="exam.at" /></span><input
        type="datetime-local" name="examAt" required></label>
    <button type="submit" class="btn primary"><fmt:message
        key="admin.createExam" /></button>
  </form>
  <p class="hint"><fmt:message key="admin.bonusHelp" /></p>
</section>
<%
  // 검토가 필요한 시장: 이의 검토(DISPUTED), 신고로 숨김(HIDDEN)
  PreparedStatement pm =
      conn.prepareStatement(
          "SELECT m.market_id, m.question, m.status, e.title, c.name, "
              + "m.report_count FROM market m JOIN exam e ON "
              + "e.exam_id=m.exam_id "
              + "JOIN course c ON c.course_id=e.course_id WHERE m.status IN "
              + "('DISPUTED','HIDDEN') ORDER BY m.status, m.market_id");
  ResultSet rm = pm.executeQuery();
  List<Object[]> review = new ArrayList<>();
  while (rm.next()) {
    review.add(
        new Object[]{rm.getInt(1), rm.getString(2), rm.getString(3),
            rm.getString(4), rm.getString(5), rm.getInt(6)});
  }
  rm.close();
  pm.close();
%>
<section class="block">
  <h2><fmt:message key="admin.review" /></h2>
  <% if (review.isEmpty()) { %>
    <p class="empty"><fmt:message key="admin.reviewNone" /></p>
  <% } %>
  <%
    for (Object[] r : review) {
      int mid = (Integer) r[0];
      boolean disputed = "DISPUTED".equals(r[2]);
      List<Option> opts = new ArrayList<>();
      PreparedStatement po =
          conn.prepareStatement(
              "SELECT option_id, label FROM market_option WHERE market_id=? "
                  + "ORDER BY sort_no");
      po.setInt(1, mid);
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
    <div class="review">
      <p>
        <span class="tag s-<%= r[2] %>"><%= Labels.msg(rb, "status." + r[2]) %></span>
        <a class="strong"
            href="<%= ctx %>/market/view.jsp?id=<%= mid %>"><%= Validator.escapeHtml((String) r[1]) %></a>
        <span class="muted"><%= Validator.escapeHtml((String) r[4]) %> ·
        <%= Validator.escapeHtml((String) r[3]) %></span>
      </p>
      <%
        if (disputed) {
          PreparedStatement pr =
              conn.prepareStatement(
                  "SELECT r.resolution_id, r.option_id, r.evidence, r.note, "
                      + "pm.name FROM resolution r JOIN member pm ON "
                      + "pm.id=r.proposer_id "
                      + "WHERE r.market_id=? AND r.status='PENDING' ORDER BY "
                      + "r.resolution_id DESC LIMIT 1");
          pr.setInt(1, mid);
          ResultSet rr = pr.executeQuery();
          if (rr.next()) {
            int resOpt = rr.getInt(2);
            String ev = rr.getString(3), note = rr.getString(4), by = rr.getString(5);
            int resId = rr.getInt(1);
            String optLabel = "";
            for (Option o : opts) {
              if (o.getId() == resOpt) optLabel = Labels.option(rb, o.getLabel());
            }
      %>
          <div class="proposal">
            <a class="evid"
                href="<%= ctx %>/upload/evidence/<%= Validator.escapeHtml(ev) %>"
                target="_blank" rel="noopener"><img
                src="<%= ctx %>/upload/evidence/<%= Validator.escapeHtml(ev) %>"
                alt=""></a>
            <div>
              <p>
                <fmt:message key="resolve.proposedResult" />
                <strong><%= optLabel %></strong>
                <span class="muted">· <%= Validator.escapeHtml(by) %></span>
              </p>
              <% if (note != null) { %>
                <p class="quote"><%= Validator.escapeHtml(note) %></p>
              <% } %>
              <ul class="disputes">
                <%
                  PreparedStatement pd =
                      conn.prepareStatement(
                          "SELECT dm.name, d.reason FROM dispute d JOIN member dm ON "
                              + "dm.id=d.member_id WHERE d.resolution_id=? ORDER BY "
                              + "d.created_at");
                  pd.setInt(1, resId);
                  ResultSet rd = pd.executeQuery();
                  while (rd.next()) {
                %>
                  <li>
                    <strong><%= Validator.escapeHtml(rd.getString(1)) %></strong>
                    <%= Validator.escapeHtml(rd.getString(2)) %>
                  </li>
                  <%
                    }
                    rd.close();
                    pd.close();
                  %>
              </ul>
            </div>
          </div>
          <%
            }
            rr.close();
            pr.close();
            } else {
          %>
        <p class="muted"><fmt:message key="admin.reports"><fmt:param
            value="<%= r[5] %>" /></fmt:message></p>
      <% } %>
      <form action="decide_process.jsp" method="post" class="decide">
        <input type="hidden" name="marketId" value="<%= mid %>">
        <% if (disputed) { %>
          <label><fmt:message key="admin.finalResult" />
            <select name="optionId">
              <% for (Option o : opts) { %>
                <option value="<%= o.getId() %>"><%= Labels.option(rb, o.getLabel()) %></option>
              <% } %>
            </select></label>
          <button type="submit" name="action" value="settle"
              class="btn primary"><fmt:message key="admin.settle" /></button>
        <% } else { %>
          <button type="submit" name="action" value="restore"
              class="btn primary"><fmt:message key="admin.restore" /></button>
        <% } %>
        <button type="submit" name="action" value="void" class="btn danger"
            onclick="return confirm('<fmt:message key="admin.voidConfirm"
            />')"><fmt:message key="admin.void" /></button>
      </form>
    </div>
  <% } %>
</section>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
