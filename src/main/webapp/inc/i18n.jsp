<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.util.Locale, java.util.ResourceBundle" %>
<%@ page import="examodds.util.Labels" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
  // 언어 결정: 세션 -> 쿠키 -> 브라우저 Locale -> 기본값 ko
  request.setCharacterEncoding("UTF-8");
  String lang = (String) session.getAttribute("lang");
  if (lang == null) {
    Cookie[] langCookies = request.getCookies();
    if (langCookies != null) {
      for (Cookie c : langCookies) {
        if ("lang".equals(c.getName())) lang = c.getValue();
      }
    }
  }
  if (lang == null) {
    lang = request.getLocale().getLanguage();
  }
  if (!"en".equals(lang)) lang = "ko";
  session.setAttribute("lang", lang);
  // application 내장 객체: 누적 방문자 수 (새 세션일 때 한 번만)
  if (session.isNew() && request.getAttribute("counted") == null) {
    synchronized (application) {
      Integer cnt = (Integer) application.getAttribute("visitCount");
      application.setAttribute("visitCount", cnt == null ? 1 : cnt + 1);
    }
    request.setAttribute("counted", true);
  }
  String ctx = request.getContextPath();
  ResourceBundle rb = Labels.bundle(lang);
%>
<fmt:setLocale value="${sessionScope.lang}" scope="request" />
<fmt:setBundle basename="bundle.message" scope="request" />
<fmt:setTimeZone value="Asia/Seoul" scope="request" />
