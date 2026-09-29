<%@page import="careshare.share.ProductMgr"%>
<%@ page contentType="text/html; charset=UTF-8"%>
<%@ page import="careshare.share.ProductBean" %>

<%
	/* 로그인 및 기관 회원 확인 */
	String memberId = (String) session.getAttribute("idKey");
	String memberType = (String) session.getAttribute("typeKey");
	
	if (memberId == null || !"AGENCY".equals(memberType)) {
	    response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	    return;
	}
	
	ProductMgr pmgr = new ProductMgr();
	
	/* 로그인한 기관 번호 조회 */
	int agencyNo = pmgr.getAgencyNo(memberId);
	
	if (agencyNo <= 0) {
	    response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
	    return;
	}
	
	/* 전달값 */
	String productNoStr = request.getParameter("product_no");
	String category = request.getParameter("category");
	String itemName = request.getParameter("item_name");
	String maker = request.getParameter("maker");
	String modelName = request.getParameter("model_name");
	String spec = request.getParameter("spec");
	String rentFeeStr = request.getParameter("rent_fee");
	String maxDaysStr = request.getParameter("max_days");
	String benefitYn = request.getParameter("benefit_yn");
	
	/* 서버 측 필수값 검사 */
	if (category == null || category.trim().equals("")
	        || itemName == null || itemName.trim().equals("")
	        || rentFeeStr == null || rentFeeStr.trim().equals("")) {
	
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}
	
	int productNo = 0;
	int rentFee = 0;
	int maxDays = 0;
	
	try {
	    if (productNoStr != null && !productNoStr.trim().equals("")) {
	        productNo = Integer.parseInt(productNoStr);
	    }
	
	    rentFee = Integer.parseInt(rentFeeStr);
	
	    if (maxDaysStr != null && !maxDaysStr.trim().equals("")) {
	        maxDays = Integer.parseInt(maxDaysStr);
	    }
	} catch (NumberFormatException e) {
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}
	
	/* 서버 측 값 검사 */
	if (rentFee < 0 || maxDays < 0) {
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}
	
	if (!"Y".equals(benefitYn) && !"N".equals(benefitYn)) {
	    benefitYn = "N";
	}
	
	/* Bean 생성 */
	ProductBean bean = new ProductBean();
	
	bean.setProductNo(productNo);
	bean.setAgencyNo(agencyNo);
	bean.setCategory(category.trim());
	bean.setItemName(itemName.trim());
	bean.setMaker(maker != null ? maker.trim() : "");
	bean.setModelName(modelName != null ? modelName.trim() : "");
	bean.setSpec(spec != null ? spec.trim() : "");
	bean.setRentFee(rentFee);
	bean.setMaxDays(maxDays);
	bean.setBenefitYn(benefitYn);
	
	/* 등록 / 수정 */
	if (productNo > 0) {
	
	    ProductBean pBean = pmgr.getProduct(productNo);
	
	    /* 존재하지 않거나 다른 기관의 제품이면 수정 불가 */
	    if (pBean == null || pBean.getAgencyNo() != agencyNo) {
	        response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
	        return;
	    }
	
	    pmgr.updateProduct(bean);
	
	} else {
	
	    pmgr.insertProduct(bean);
	}
	
	response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
%>