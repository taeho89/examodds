<%@ page pageEncoding="UTF-8" %>
<%@ page import="examodds.util.Access" %>
<%
  // 수강생만 통과한다 (loginCheck.jsp, dbconn.jsp 다음에 포함한다).
  // 과목은 courseId -> examId -> 시장 id(id 또는 marketId) 순으로 찾는다.
  int courseId = Access.toInt(request.getParameter("courseId"), 0);
  if (courseId == 0) {
    int pe = Access.toInt(request.getParameter("examId"), 0);
    if (pe > 0) courseId = Access.courseOfExam(conn, pe);
  }
  if (courseId == 0) {
    int pm = Access.toInt(request.getParameter("id"), 0);
    if (pm == 0) pm = Access.toInt(request.getParameter("marketId"), 0);
    if (pm > 0) courseId = Access.courseOfMarket(conn, pm);
  }
  long myPoints = courseId == 0 ? -1 : Access.points(conn, loginId, courseId);
  if (myPoints < 0) {
    conn.close();
    response.sendRedirect(
        request.getContextPath()
            + "/course/list.jsp?error="
            + (courseId == 0 ? "not_found" : "not_enrolled"));
    return;
  }
  session.setAttribute("courseId", courseId);
%>
