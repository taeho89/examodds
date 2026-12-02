<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.home" />
</jsp:include>
<% String me = (String) session.getAttribute("loginId"); %>
<section class="lead">
  <p class="kicker">ExamOdds</p>
  <h1><fmt:message key="site.tagline" /></h1>
  <ol class="intro">
    <li><fmt:message key="main.intro1" /></li>
    <li><fmt:message key="main.intro2" /></li>
    <li><fmt:message key="main.intro3" /></li>
  </ol>
  <% if (me == null) { %>
    <p class="actions">
      <a class="btn primary" href="member/login.jsp"><fmt:message
          key="menu.login" /></a>
      <a class="btn" href="member/join.jsp"><fmt:message key="menu.join" /></a>
    </p>
  <% } %>
</section>
<%
  if (me != null) {
    // 내 과목의 시장 상태를 먼저 최신으로 (스케줄러 없이 열 때 전환한다)
    PreparedStatement pc =
        conn.prepareStatement(
            "SELECT c.course_id, c.name, c.semester, en.points, "
                + "(SELECT COUNT(*) FROM market m JOIN exam e ON "
                + "e.exam_id=m.exam_id WHERE e.course_id=c.course_id AND "
                + "m.status='OPEN') AS open_cnt, "
                + "(SELECT x.title FROM exam x WHERE x.course_id=c.course_id "
                + "AND x.exam_at > NOW() ORDER BY x.exam_at LIMIT 1) AS "
                + "next_exam, "
                + "(SELECT x.exam_at FROM exam x WHERE "
                + "x.course_id=c.course_id AND x.exam_at > NOW() ORDER BY "
                + "x.exam_at LIMIT 1) AS next_at "
                + "FROM enrollment en JOIN course c ON "
                + "c.course_id=en.course_id WHERE en.member_id=? ORDER BY "
                + "en.joined_at");
    pc.setString(1, me);
    ResultSet rc = pc.executeQuery();
    List<Object[]> mine = new ArrayList<>();
    while (rc.next()) {
      mine.add(
          new Object[]{rc.getInt(1), rc.getString(2), rc.getString(3),
              rc.getLong(4), rc.getInt(5), rc.getString(6), rc.getTimestamp(7)});
    }
    rc.close();
    pc.close();
    for (Object[] c : mine) MarketState.refreshCourse(conn, (Integer) c[0]);
%>
  <section class="block">
    <h2><fmt:message key="main.myCourses" /></h2>
    <% if (mine.isEmpty()) { %>
      <p class="empty">
        <fmt:message key="main.noCourse" />
        <a href="course/list.jsp"><fmt:message key="course.joinTitle" /></a>
      </p>
    <% } else { %>
      <table class="tbl">
        <thead>
          <tr>
            <th><fmt:message key="course.name" /></th>
            <th><fmt:message key="course.nextExam" /></th>
            <th class="r"><fmt:message key="course.openMarkets" /></th>
            <th class="r"><fmt:message key="course.points" /></th>
          </tr>
        </thead>
        <tbody>
          <% for (Object[] c : mine) { %>
            <tr>
              <td>
                <a class="strong"
                    href="course/home.jsp?courseId=<%= c[0] %>"><%= Validator.escapeHtml((String) c[1]) %></a>
                <span class="muted"><%= c[2] %></span>
              </td>
              <td>
                <% if (c[5] != null) { %><%= Validator.escapeHtml((String) c[5]) %>
                  <span class="muted"><fmt:formatDate
                      value="<%= (Timestamp) c[6] %>" type="date"
                      dateStyle="medium" /></span><% } else { %><span
                      class="muted">-</span><% } %>
              </td>
              <td class="r num"><%= c[4] %></td>
              <td class="r num"><fmt:formatNumber value="<%= (Long) c[3] %>"
                  />P</td>
            </tr>
          <% } %>
        </tbody>
      </table>
    <% } %>
  </section>
  <%
    List<Object> args = new ArrayList<>();
    args.add(me);
    List<Board.Row> soon = Board.load(conn,
        "m.status='OPEN' AND e.course_id IN (SELECT course_id FROM enrollment WHERE member_id=?)", args, me);
    soon.sort(Comparator.comparing((Board.Row r) -> r.closeAt));
    if (soon.size() > 5) soon = soon.subList(0, 5);
  %>
  <section class="block">
    <h2><fmt:message key="main.closingSoon" /></h2>
    <% if (soon.isEmpty()) { %>
      <p class="empty"><fmt:message key="main.noOpen" /></p>
    <% } else { %>
      <table class="tbl board">
        <thead>
          <tr>
            <th><fmt:message key="market.question" /></th>
            <th><fmt:message key="market.forecast" /></th>
            <th class="r"><fmt:message key="market.closeAt" /></th>
          </tr>
        </thead>
        <tbody>
          <%
            for (Board.Row r : soon) {
              int k = r.shown();
          %>
            <tr>
              <td class="q">
                <a href="market/view.jsp?id=<%= r.id %>"><%= Validator.escapeHtml(r.question) %></a>
              </td>
              <td class="pred">
                <span class="lbl"><%= Labels.option(rb, r.options.get(k).getLabel()) %></span>
                <span class="bar"><i
                    style="width:<%= Labels.pct(r.prob[k]) %>%"></i></span>
                <span class="num"><%= Labels.pct(r.prob[k]) %>%</span>
              </td>
              <td class="r muted"><%= Labels.remaining(rb, r.closeAt) %></td>
            </tr>
          <% } %>
        </tbody>
      </table>
    <% } %>
  </section>
<% } %>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
