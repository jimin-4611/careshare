<%@ page contentType="text/html; charset=UTF-8"%>
<%@ page import="careshare.share.ItemBean" %>
<%@ page import="careshare.share.ItemMgr" %>
<%@ page import="careshare.share.ProductBean" %>
<%@ page import="careshare.share.ProductMgr" %>

<%
/* 로그인 및 기관 회원 확인 */
String memberId = (String) session.getAttribute("idKey");
String memberType = (String) session.getAttribute("typeKey");

if (memberId == null || !"AGENCY".equals(memberType)) {
    response.sendRedirect(request.getContextPath() + "/member/login.jsp");
    return;
}

ItemMgr imgr = new ItemMgr();
ProductMgr pmgr = new ProductMgr();

int agencyNo = pmgr.getAgencyNo(memberId);

if (agencyNo <= 0) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}

/* 전달값 */
String itemNoStr = request.getParameter("item_no");
String productNoStr = request.getParameter("product_no");
String quantityStr = request.getParameter("quantity");
String grade = request.getParameter("grade");
String status = request.getParameter("status");
String lastCleanDate = request.getParameter("last_clean_date");

/* 제품 번호 확인 */
int productNo = 0;

try {
    productNo = Integer.parseInt(productNoStr);
} catch (Exception e) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}

/* 실제 존재하는 제품인지 확인 */
ProductBean product = pmgr.getProduct(productNo);

if (product == null || product.getAgencyNo() != agencyNo) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}

/* 상태 등급 검사 */
if (!"H".equals(grade)
        && !"M".equals(grade)
        && !"L".equals(grade)) {

    response.sendRedirect(
        request.getContextPath()
        + "/share/itemForm.jsp?product_no="
        + productNo
    );
    return;
}

/* 빈 소독일은 null 처리 */
if (lastCleanDate != null
        && lastCleanDate.trim().equals("")) {
    lastCleanDate = null;
}


/* ═══════════════════════════════════════
   수정
   ═══════════════════════════════════════ */

if (itemNoStr != null && !itemNoStr.trim().equals("")) {

    int itemNo = 0;

    try {
        itemNo = Integer.parseInt(itemNoStr);
    } catch (NumberFormatException e) {
        response.sendRedirect(
            request.getContextPath()
            + "/share/itemList.jsp?sel="
            + productNo
        );
        return;
    }

    ItemBean oldItem = imgr.getItem(itemNo);

    /* 존재하지 않거나 다른 제품의 실물인 경우 */
    if (oldItem == null
            || oldItem.getProductNo() != productNo) {

        response.sendRedirect(
            request.getContextPath()
            + "/share/itemList.jsp?sel="
            + productNo
        );
        return;
    }

    /* 허용된 상태값 검사 */
    if (!"AVAILABLE".equals(status)
            && !"RESERVED".equals(status)
            && !"RENTED".equals(status)
            && !"CHECKING".equals(status)
            && !"REPAIR".equals(status)
            && !"DISCARDED".equals(status)) {

        response.sendRedirect(
            request.getContextPath()
            + "/share/itemForm.jsp?no="
            + itemNo
        );
        return;
    }

    ItemBean bean = new ItemBean();

    bean.setItemNo(itemNo);
    bean.setProductNo(productNo);

    /* 관리번호는 수정하지 않음 */
    bean.setMgmtNo(oldItem.getMgmtNo());

    bean.setGrade(grade);
    bean.setStatus(status);
    bean.setLastCleanDate(lastCleanDate);

    imgr.updateItem(bean);


/* ═══════════════════════════════════════
   신규 등록
   ═══════════════════════════════════════ */
} else {
    int quantity = 0;

    try {
        quantity = Integer.parseInt(quantityStr);
    } catch (Exception e) {
        response.sendRedirect(
            request.getContextPath()
            + "/share/itemForm.jsp?product_no="
            + productNo
        );
        return;
    }

    /* 비정상적인 수량 방지 */
    if (quantity < 1 || quantity > 100) {
        response.sendRedirect(
            request.getContextPath()
            + "/share/itemForm.jsp?product_no="
            + productNo
        );
        return;
    }

    for (int i = 0; i < quantity; i++) {
        ItemBean bean = new ItemBean();
        bean.setProductNo(productNo);

        /* 관리번호 자동 부여 */
        bean.setMgmtNo(imgr.getNextMgmtNo(productNo));

        bean.setGrade(grade);

        /* 신규 실물은 대여 가능 상태 */
        bean.setStatus("AVAILABLE");

        bean.setLastCleanDate(lastCleanDate);

        imgr.insertItem(bean);
    }
}

/* 처리 완료 후 해당 제품의 실물 목록으로 이동 */
response.sendRedirect(
    request.getContextPath()
    + "/share/itemList.jsp?sel="
    + productNo
);
%>