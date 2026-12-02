<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  // 언어를 세션과 쿠키(30일)에 저장하고 이전 페이지로 돌아간다
  String lang = "en".equals(request.getParameter("lang")) ? "en" : "ko";
  session.setAttribute("lang", lang);
  Cookie c = new Cookie("lang", lang);
  c.setMaxAge(60 * 60 * 24 * 30);
  c.setPath(request.getContextPath());
  response.addCookie(c);
  // 같은 사이트의 Referer 로만 돌아간다 (열린 리디렉션 방지)
  String back = request.getHeader("Referer");
  String base = request.getScheme()
      + "://"
      + request.getServerName()
      + ":"
      + request.getServerPort()
      + request.getContextPath()
      + "/";
  String base80 = request.getScheme()
      + "://"
      + request.getServerName()
      + request.getContextPath()
      + "/";
  if (back == null || !(back.startsWith(base) || back.startsWith(base80))) {
    back = request.getContextPath() + "/main.jsp";
  }
  response.sendRedirect(back);
%>
