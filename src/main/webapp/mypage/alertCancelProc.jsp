<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   반납 알림 신청 취소      담당 : 케어 ① (팀장)
   기능 : MYP-04 / 테이블 : return_alert
   마이페이지의 "알림 신청" 칸에서 부른다.
   알림을 새로 신청하는 일은 쉐어 쪽(share/returnAlertProc.jsp)이 맡는다.

   10월 8일 추가 — 기관 상세(share/agencyDetail.jsp)에서도 취소할 수 있게 했다.
     마이페이지에서   : alert_no 를 보낸다                     → 마이페이지 알림 신청 칸으로 돌아간다
     기관 상세에서     : product_no 와 agency_no 를 보낸다       → 그 기관 상세로 돌아간다 (cancel=1 을 붙인다)
   기관 상세 쪽 폼 예 :
     <form method="post" action=".../mypage/alertCancelProc.jsp">
       <input type="hidden" name="product_no" value="제품 번호">
       <input type="hidden" name="agency_no"  value="기관 번호">
       <button type="submit">알림 신청 취소</button>
     </form>
   ════════════════════════════════════════════════════════════════ */

String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

int alertNo = 0, productNo = 0, agencyNo = 0;
try { alertNo   = Integer.parseInt(request.getParameter("alert_no"));   } catch (Exception e2) {}
try { productNo = Integer.parseInt(request.getParameter("product_no")); } catch (Exception e2) {}
try { agencyNo  = Integer.parseInt(request.getParameter("agency_no"));  } catch (Exception e2) {}

/* 남의 신청은 SQL 에서 아이디를 함께 보므로 지워지지 않는다 */
MyPageMgr mgr = new MyPageMgr();
if (alertNo > 0)        mgr.deleteAlert(alertNo, loginId);
else if (productNo > 0) mgr.deleteAlertByProduct(productNo, loginId);

/* 기관 상세에서 눌렀으면 그 화면으로, 아니면 마이페이지로 돌아간다 */
if (agencyNo > 0) {
	response.sendRedirect(request.getContextPath() + "/share/agencyDetail.jsp?agency_no=" + agencyNo + "&cancel=1");
} else {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=alert&msg=a1");
}
%>
