<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  String id = request.getParameter("id");
  String pw = request.getParameter("password");
  String saveId = request.getParameter("saveId");
  if (id == null || pw == null || id.isEmpty() || pw.isEmpty()) {
    Web.go(conn, response, ctx + "/member/login.jsp?error=login_fail");
    return;
  }
  String sql = "SELECT id, name, role FROM member WHERE id=? AND password=?";
  PreparedStatement ps = conn.prepareStatement(sql);
  ps.setString(1, id.trim());
  ps.setString(2, PasswordUtil.sha256(pw));
  ResultSet rs = ps.executeQuery();
  if (!rs.next()) {
    rs.close();
    ps.close();
    Web.go(conn, response, ctx + "/member/login.jsp?error=login_fail");
    return;
  }
  // 로그인 성공: 세션 고정 공격을 막기 위해 세션 id 를 새로 받고 정보를 저장한다
  request.changeSessionId();
  session.setAttribute("loginId", rs.getString("id"));
  session.setAttribute("loginName", rs.getString("name"));
  session.setAttribute("loginRole", rs.getString("role"));
  rs.close();
  ps.close();
  // 아이디 저장 쿠키: 체크하면 30일, 해제하면 삭제(maxAge 0)
  Cookie c = new Cookie("saveId", id.trim());
  c.setPath(ctx);
  if ("1".equals(saveId)) c.setMaxAge(60 * 60 * 24 * 30);
  else c.setMaxAge(0);
  response.addCookie(c);
  // 가입한 과목이 하나뿐이면 그 과목을 현재 과목으로 둔다
  PreparedStatement p2 =
      conn.prepareStatement(
          "SELECT course_id FROM enrollment WHERE member_id=? ORDER BY "
              + "joined_at");
  p2.setString(1, id.trim());
  ResultSet r2 = p2.executeQuery();
  if (r2.next()) session.setAttribute("courseId", r2.getInt(1));
  r2.close();
  p2.close();
  Web.go(conn, response, ctx + "/main.jsp");
%>
