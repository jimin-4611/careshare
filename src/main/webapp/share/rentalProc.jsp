<%@page import="careshare.share.RentalBean"%>
<%@page import="careshare.share.RentalMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%
	/* 기관 회원만 처리 */
	if (!"AGENCY".equals(session.getAttribute("typeKey"))) {
	    response.sendRedirect(request.getContextPath() + "/index.jsp");
	    return;
	}

	String act = request.getParameter("act");
	
	if ("approve".equals(act)) {
	    String rentalNoStr = request.getParameter("rental_no");
	    String itemNoStr = request.getParameter("item_no");
	
	    /* 필수값 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
	        return;
	    }
	
	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);
	
	        RentalMgr rmgr = new RentalMgr();
	        
	        /* 반납 대상 회원 조회 */
	        RentalBean rental = rmgr.getRental(rentalNo);
	        
	        /* 반납 처리 */
	        rmgr.returnRental(rentalNo, itemNo);
	        
	        /* 대여 신뢰등급 재산정 */
	        if(rental != null){
	        	rmgr.updateRentGrade(rental.getMemberId());
	        }
	
	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RENTED");
	    return;
	}else if("reject".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String reason = request.getParameter("reason");
		
		/* 대여 번호와 거절 사유 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || reason == null || reason.trim().equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        rmgr.rejectRental(rentalNo, reason.trim());

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	} else if("receive".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String itemNoStr = request.getParameter("item_no");
		
		/* 대여 번호와 배정된 실물 번호 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=APPROVED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        rmgr.receiveRental(rentalNo, itemNo);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=APPROVED");
	    return;
	}else if("return".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String itemNoStr = request.getParameter("item_no");
		
		/* 대여 번호와 실물 번호 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RENTED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        rmgr.returnRental(rentalNo, itemNo);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }

	    response.sendRedirect(
	        request.getContextPath() + "/share/rentalManage.jsp?st=RENTED"
	    );
	    return;
	}else if("check".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
	    String itemNoStr = request.getParameter("item_no");
	    String checkResult = request.getParameter("check_result");
	    String checkMemo = request.getParameter("check_memo");
	    String cleanYn = request.getParameter("clean_yn");
	    
	    if(!"Y".equals(cleanYn)){
	    	response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	    	return;
	    }

	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("") || checkResult == null || checkResult.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	        return;
	    }

	    if (!"NORMAL".equals(checkResult) && !"REPAIR".equals(checkResult) && !"DISCARDED".equals(checkResult)) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        rmgr.checkRental(rentalNo, itemNo, checkResult, checkMemo);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	    return;
	}
	
	response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
%>