<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%
  MarketState.refreshCourse(conn, courseId);
  // 과목 이름과 시험 목록
  String courseName = "";
  PreparedStatement pn =
      conn.prepareStatement(
          "SELECT name, semester FROM course WHERE course_id=?");
  pn.setInt(1, courseId);
  ResultSet rn = pn.executeQuery();
  String semester = "";
  if (rn.next()) {
    courseName = rn.getString(1);
    semester = rn.getString(2);
  }
  rn.close();
  pn.close();
  List<Object[]> exams = new ArrayList<>();
  // {id, title, examAt(Timestamp), future(boolean)}
  PreparedStatement pe =
      conn.prepareStatement(
          "SELECT exam_id, title, exam_at, (exam_at > NOW()) FROM exam WHERE "
              + "course_id=? ORDER BY exam_at");
  pe.setInt(1, courseId);
  ResultSet re = pe.executeQuery();
  while (re.next()) {
    exams.add(
        new Object[]{re.getInt(1), re.getString(2), re.getTimestamp(3),
            re.getInt(4) == 1});
  }
  re.close();
  pe.close();
  // 시험 선택: examId 파라미터 -> 가장 가까운 앞으로의 시험 -> 마지막 시험
  int examId = Access.toInt(request.getParameter("examId"), 0);
  Object[] cur = null;
  for (Object[] e : exams) if ((Integer) e[0] == examId) cur = e;
  if (cur == null) {
    for (Object[] e : exams) if ((Boolean) e[3]) {
      cur = e;
      break;
    }
    if (cur == null && !exams.isEmpty()) cur = exams.get(exams.size() - 1);
  }
  if (cur != null) examId = (Integer) cur[0];
  String sort = request.getParameter("sort");
  if (!"part".equals(sort) && !"close".equals(sort)) sort = "conv";
  List<Board.Row> rows = new ArrayList<>();
  if (cur != null) {
    List<Object> args = new ArrayList<>();
    args.add(examId);
    rows = Board.load(conn, "m.exam_id=? AND m.status IN ('OPEN','CLOSED')",
        args, loginId);
    if ("part".equals(sort)) rows.sort((a, b) -> b.participants - a.participants);
    else if ("close".equals(sort)) {
      rows.sort(Comparator.comparing((Board.Row r) -> r.closeAt));
    }
    else rows.sort((a, b) -> Double.compare(b.conviction(), a.conviction()));
    // 기본: 확신도 순 = 먼저 공부할 순서
  }
  // 랭킹: 총자산 = 보유 포인트 + 진행 중 포지션의 현재 가치
  Stats.Result st = Stats.compute(conn, courseId);
  request.setAttribute("stats", st);
  List<Stats.Standing> rank = Stats.standings(conn, courseId);
  int myRank = 0;
  long myAssets = 0;
  for (Stats.Standing sd : rank) if (sd.id.equals(loginId)) {
    myRank = sd.rank;
    myAssets = sd.assets;
  }
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.courses" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<div class="pagehead">
  <div>
    <p class="kicker"><%= Validator.escapeHtml(courseName) %> ·
    <%= semester %></p>
    <h1><fmt:message key="home.board" /></h1>
  </div>
  <dl class="stats">
    <div>
      <dt><fmt:message key="course.points" /></dt>
      <dd class="num"><fmt:formatNumber value="<%= myPoints %>" />P</dd>
    </div>
    <div>
      <dt><fmt:message key="home.assets" /></dt>
      <dd class="num"><fmt:formatNumber value="<%= myAssets %>" />P</dd>
    </div>
    <div>
      <dt><fmt:message key="home.rank" /></dt>
      <dd class="num">
        <%= myRank %><span class="muted">
          / <%= rank.size() %></span>
      </dd>
    </div>
  </dl>
</div>
<% if (cur == null) { %>
  <p class="empty"><fmt:message key="home.noExam" /></p>
<% } else { %>
  <form method="get" action="home.jsp" class="toolbar">
    <input type="hidden" name="courseId" value="<%= courseId %>">
    <label><fmt:message key="exam.select" />
      <select name="examId" onchange="this.form.submit()">
        <% for (Object[] e : exams) { %>
          <option value="<%= e[0] %>"
              <%= (Integer) e[0] == examId ? "selected" : "" %>><%= Validator.escapeHtml((String) e[1]) %>
              · <%= new java.text.SimpleDateFormat("M/d").format((Timestamp) e[2]) %></option>
        <% } %>
      </select></label>
    <span class="sortlinks"><fmt:message key="home.sort" />
      <a href="home.jsp?courseId=<%= courseId %>&examId=<%= examId %>&sort=conv"
          class="<%= "conv".equals(sort) ? "on" : "" %>"><fmt:message
          key="home.sortConv" /></a>
      <a href="home.jsp?courseId=<%= courseId %>&examId=<%= examId %>&sort=part"
          class="<%= "part".equals(sort) ? "on" : "" %>"><fmt:message
          key="home.sortPart" /></a>
      <a href="home.jsp?courseId=<%= courseId %>&examId=<%= examId %>&sort=close"
          class="<%= "close".equals(sort) ? "on" : "" %>"><fmt:message
          key="home.sortClose" /></a></span>
    <span class="toolbar-r">
      <a class="btn"
          href="<%= ctx %>/market/list.jsp?examId=<%= examId %>"><fmt:message
          key="market.all" /></a>
      <a class="btn primary"
          href="<%= ctx %>/market/create.jsp?examId=<%= examId %>"><fmt:message
          key="market.create" /></a>
    </span>
  </form>
  <% if (rows.isEmpty()) { %>
    <p class="empty"><fmt:message key="home.noMarket" /></p>
  <% } else { %>
    <%
      List<Board.Row> picks = new ArrayList<>(rows);
      picks.sort((a, b2) -> Double.compare(b2.conviction(), a.conviction()));
      if (picks.size() > 3) picks = picks.subList(0, 3);
    %>
    <p class="kicker picks-h"><fmt:message key="home.picks" /></p>
    <ol class="picks">
      <%
        int pickNo = 0;
        for (Board.Row pr : picks) {
          pickNo++;
          int pickK = pr.shown();
      %>
        <li>
          <span class="pick-no num"><%= pickNo %></span>
          <a href="<%= ctx %>/market/view.jsp?id=<%= pr.id %>"
              class="pick-q"><%= Validator.escapeHtml(pr.question) %></a>
          <span class="pick-val"><span
              class="pick-pct
              num"><%= Labels.pct(pr.prob[pickK]) %><small>%</small></span>
            <span class="pick-lb"><%= Labels.option(rb, pr.options.get(pickK).getLabel()) %></span></span>
        </li>
      <% } %>
    </ol>
    <table class="tbl board">
      <thead>
        <tr>
          <th><fmt:message key="market.question" /></th>
          <th><fmt:message key="market.forecast" /></th>
          <th class="bar-col"><fmt:message key="market.trend" /></th>
          <th class="r"><fmt:message key="market.participants" /></th>
          <th><fmt:message key="market.reason" /></th>
        </tr>
      </thead>
      <tbody>
        <%
          for (Board.Row r : rows) {
            int k = r.shown();
            int pct = Labels.pct(r.prob[k]);
            boolean hot = "YESNO".equals(r.type) ? (pct >= 65 || pct <= 35) : pct >= 40;
        %>
          <tr<%= "CLOSED".equals(r.status) ? " class=\"dim\"" : "" %>>
            <td class="q">
              <a href="<%= ctx %>/market/view.jsp?id=<%= r.id %>"><%= Validator.escapeHtml(r.question) %></a>
              <% if ("CLOSED".equals(r.status)) { %>
                <span class="tag s-CLOSED"><fmt:message key="status.CLOSED"
                    /></span>
              <% } %>
            </td>
            <td class="pred">
              <span class="lbl"><%= Labels.option(rb, r.options.get(k).getLabel()) %></span>
              <span class="num pct<%= hot ? " hot" : "" %>"><%= pct %>%</span>
            </td>
            <td class="bar-col"><%= Chart.spark(Chart.history(conn, r.id, r.options.size()), k, hot) %></td>
            <td class="r num"><%= r.participants %></td>
            <td class="memo">
              <% if (r.memoLocked) { %>
                <span class="locked"><fmt:message key="memo.locked" /></span>
              <% } else if (r.lastMemo != null) { %><%= Validator.escapeHtml(r.lastMemo) %>
              <% } else { %>
                <span class="muted">-</span>
              <% } %>
            </td>
          </tr>
        <% } %>
      </tbody>
    </table>
    <p class="note"><fmt:message key="home.boardNote" /></p>
  <% } %>
<% } %>
<div class="cols">
  <section class="block">
    <h2><fmt:message key="home.ranking" /></h2>
    <table class="tbl compact">
      <thead>
        <tr>
          <th>#</th>
          <th><fmt:message key="member.name" /></th>
          <th class="r"><fmt:message key="home.assets" /></th>
          <th class="r"><fmt:message key="course.points" /></th>
        </tr>
      </thead>
      <tbody>
        <%
          for (int i = 0; i < rank.size() && i < 10; i++) {
            Stats.Standing r = rank.get(i);
            boolean isMe = r.id.equals(loginId);
        %>
          <tr class="<%= isMe ? "me" : "" %>">
            <td class="num"><%= r.rank %></td>
            <td>
              <%= Validator.escapeHtml(r.name) %>
              <jsp:include page="/inc/badge.jsp">
                <jsp:param name="mid" value="<%= r.id %>" />
              </jsp:include>
            </td>
            <td class="r num"><fmt:formatNumber value="<%= r.assets %>" /></td>
            <td class="r num muted"><fmt:formatNumber value="<%= r.points %>"
                /></td>
          </tr>
        <% } %>
      </tbody>
    </table>
    <p class="note"><fmt:message key="home.rankNote" /></p>
  </section>
  <section class="block">
    <h2><fmt:message key="home.recent" /></h2>
    <%
      // recent 쿠키: 최근 본 시장 id 를 '-' 로 이은 값
      List<Integer> recentIds = new ArrayList<>();
      Cookie[] cks = request.getCookies();
      if (cks != null) {
        for (Cookie c : cks) {
          if ("recent".equals(c.getName()) && c.getValue().matches("[0-9-]{1,40}")) {
            for (String s : c.getValue().split("-")) {
              if (!s.isEmpty()) recentIds.add(Integer.parseInt(s));
            }
          }
        }
      }
      boolean anyRecent = false;
    %>
    <ul class="plain">
      <%
        for (int rid : recentIds) {
          PreparedStatement pq =
              conn.prepareStatement(
                  "SELECT m.question FROM market m JOIN exam e ON "
                      + "e.exam_id=m.exam_id WHERE m.market_id=? AND e.course_id=?");
          pq.setInt(1, rid);
          pq.setInt(2, courseId);
          ResultSet rq = pq.executeQuery();
          if (rq.next()) {
            anyRecent = true;
      %>
          <li>
            <a href="<%= ctx %>/market/view.jsp?id=<%= rid %>"><%= Validator.escapeHtml(rq.getString(1)) %></a>
          </li>
          <%
            }
            rq.close();
            pq.close();
            }
          %>
    </ul>
    <% if (!anyRecent) { %>
      <p class="empty small"><fmt:message key="home.noRecent" /></p>
    <% } %>
  </section>
</div>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
