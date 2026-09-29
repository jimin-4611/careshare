<%@page import="careshare.common.UploadFileBean"%>
<%@page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy"%>
<%@page import="com.oreilly.servlet.MultipartRequest"%>
<%@page import="java.io.File"%>
<%@page import="careshare.common.UploadPath"%>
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

	/* 파일 업로드 폴더 */
	String tempDir = UploadPath.ROOT + "/temp";
	String productDir = UploadPath.PRODUCT;

	File tempFolder = new File(tempDir);
	File productFolder = new File(productDir);

	if (!tempFolder.exists()) {
	    tempFolder.mkdirs();
	}

	if (!productFolder.exists()) {
	    productFolder.mkdirs();
	}

	/* multipart 요청 처리 */
	MultipartRequest multi = null;

	try {
	    multi = new MultipartRequest(
	        request,
	        tempDir,
	        UploadPath.MAX_SIZE,
	        "UTF-8",
	        new DefaultFileRenamePolicy()
	    );
	} catch (Exception e) {
	    e.printStackTrace();
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}

	/* 전달값 */
	String productNoStr = multi.getParameter("product_no");
	String category = multi.getParameter("category");
	String itemName = multi.getParameter("item_name");
	String maker = multi.getParameter("maker");
	String modelName = multi.getParameter("model_name");
	String spec = multi.getParameter("spec");
	String rentFeeStr = multi.getParameter("rent_fee");
	String maxDaysStr = multi.getParameter("max_days");
	String benefitYn = multi.getParameter("benefit_yn");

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

	    /* 제품 등록 후 생성된 product_no 받기 */
	    productNo = pmgr.insertProduct(bean);
	}

	/* 제품 사진 처리 */
	String photoOrigin = multi.getOriginalFileName("photo");
	String photoSaved = multi.getFilesystemName("photo");

	if (photoSaved != null && productNo > 0) {

	    File src = new File(tempDir, photoSaved);

	    String savedName = UploadPath.savedName(photoSaved);
	    File dest = new File(productDir, savedName);

	    boolean moved = src.renameTo(dest);

	    if (moved) {

	        /* 기존 대표 사진 조회 */
	        UploadFileBean oldFile = pmgr.getProductFile(productNo);

	        if (oldFile != null) {

	            /* 기존 실제 파일 삭제 */
	            File oldPhoto = new File(
	                UploadPath.PRODUCT,
	                oldFile.getSavedName()
	            );

	            if (oldPhoto.exists()) {
	                oldPhoto.delete();
	            }

	            /* 기존 DB 파일 정보 삭제 */
	            pmgr.deleteProductFile(productNo);
	        }

	        /* 새 대표 사진 정보 등록 */
	        UploadFileBean fileBean = new UploadFileBean();

	        fileBean.setTargetNo(productNo);
	        fileBean.setOriginName(photoOrigin);
	        fileBean.setSavedName(savedName);
	        fileBean.setFileSize((int) dest.length());

	        pmgr.insertProductFile(fileBean);
	    }
	}
	response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
%>