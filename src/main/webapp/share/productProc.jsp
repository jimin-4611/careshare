<%@page import="careshare.share.AgencyBean"%>
<%@page import="careshare.share.AgencyMgr"%>
<%@page import="careshare.common.UploadFileBean"%>
<%@page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy"%>
<%@page import="com.oreilly.servlet.MultipartRequest"%>
<%@page import="java.io.File"%>
<%@page import="careshare.common.UploadPath"%>
<%@page import="careshare.share.ProductMgr"%>
<%@ page contentType="text/html; charset=UTF-8"%>
<%@ page import="careshare.share.ProductBean" %>
<%@ page import="javax.imageio.ImageIO" %>
<%@ page import="javax.imageio.ImageReader" %>
<%@ page import="javax.imageio.stream.ImageInputStream" %>
<%@ page import="java.util.Iterator" %>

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
	
	/* 기관 유형 조회 */
	// 승인된 기관만 제품 등록·수정 가능하도록 확인 (10월2일21시수정)
	AgencyMgr agencyMgr = new AgencyMgr();
	AgencyBean agency = agencyMgr.getAgency(agencyNo);

	if (agency == null || !"APPROVED".equals(agency.getApproveStatus())) {
	    response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
	    return;
	}

	/* 파일 업로드 폴더 */
	String productDir = UploadPath.PRODUCT;

	File productFolder = new File(productDir);

	if (!productFolder.exists()) {
	    productFolder.mkdirs();
	}

	/* multipart 요청 처리 */
	MultipartRequest multi = null;

	try {
	    multi = new MultipartRequest(
	        request,
	        productDir,
	        UploadPath.MAX_SIZE,
	        "UTF-8",
	        new DefaultFileRenamePolicy()
	    );
	} catch (Exception e) {
	    e.printStackTrace();
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}
	
	/* 상품 이미지 파일 형식 검증 (JPG / JPEG / PNG) */
	String uploadedName = multi.getFilesystemName("photo");

	if (uploadedName != null) {
	    File uploadedFile = new File(productDir, uploadedName);
	    String originalName = multi.getOriginalFileName("photo");

	    String extension = "";
	    int dotIndex = originalName != null ? originalName.lastIndexOf('.') : -1;

	    if (dotIndex >= 0) {
	        extension = originalName.substring(dotIndex + 1).toLowerCase(java.util.Locale.ROOT);
	    }

	    boolean validImage = false;

	    if ("jpg".equals(extension) || "jpeg".equals(extension) || "png".equals(extension)) {
	        try (ImageInputStream imageStream = ImageIO.createImageInputStream(uploadedFile)) {
	            if (imageStream != null) {
	                Iterator<ImageReader> readers = ImageIO.getImageReaders(imageStream);

	                if (readers.hasNext()) {
	                    ImageReader reader = readers.next();
	                    try {
	                        String format = reader.getFormatName();
	                        validImage = ("jpg".equals(extension) || "jpeg".equals(extension))
	                                ? "JPEG".equalsIgnoreCase(format)
	                                : "PNG".equalsIgnoreCase(format);
	                    } finally {
	                        reader.dispose();
	                    }
	                }
	            }
	        } catch (Exception e) {
	            validImage = false;
	        }
	    }

	    if (!validImage) {
	        uploadedFile.delete();
	        out.println("<script>");
	        out.println("alert('JPG, JPEG, PNG 형식의 이미지만 업로드할 수 있습니다.');");
	        out.println("history.back();");
	        out.println("</script>");
	        return;
	    }
	}
	
	/* 등록·수정 실패 시 삭제할 신규 업로드 파일 */
	File pendingPhoto = uploadedName != null ? new File(productDir, uploadedName) : null;

	/* 전달값 */
	String productNoStr = multi.getParameter("product_no");
	String category = multi.getParameter("category");
	String targetType = multi.getParameter("target_type");
	String itemName = multi.getParameter("item_name");
	String maker = multi.getParameter("maker");
	String modelName = multi.getParameter("model_name");
	String spec = multi.getParameter("spec");
	String rentFeeStr = multi.getParameter("rent_fee");
	String maxDaysStr = multi.getParameter("max_days");
	String benefitYn = multi.getParameter("benefit_yn");

	/* 서버 측 필수값 검사 */
	if (category == null || category.trim().equals("")
			|| targetType == null || targetType.trim().equals("")
	        || itemName == null || itemName.trim().equals("")
	        || rentFeeStr == null || rentFeeStr.trim().equals("")) {

		/* 처리 실패 시 새로 업로드한 파일 삭제 */
		if (pendingPhoto != null && pendingPhoto.exists()) pendingPhoto.delete();
		
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}
	
	if (!"SENIOR".equals(targetType)
	        && !"DISABLED".equals(targetType)
	        && !"INFANT".equals(targetType)) {

		/* 처리 실패 시 새로 업로드한 파일 삭제 */
		if (pendingPhoto != null && pendingPhoto.exists()) pendingPhoto.delete();
		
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
		/* 처리 실패 시 새로 업로드한 파일 삭제 */
		if (pendingPhoto != null && pendingPhoto.exists()) pendingPhoto.delete();
		
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}

	/* 서버 측 값 검사 */
	if (rentFee < 0 || maxDays < 0) {
		/* 처리 실패 시 새로 업로드한 파일 삭제 */
		if (pendingPhoto != null && pendingPhoto.exists()) pendingPhoto.delete();
		
	    response.sendRedirect(request.getContextPath() + "/share/productForm.jsp");
	    return;
	}

	if (!"Y".equals(benefitYn) && !"N".equals(benefitYn)) {
	    benefitYn = "N";
	}
	
	/* 지정 사업소의 어르신 복지용구만 급여 적용 가능 */
	if (!"BRANCH".equals(agency.getAgencyType())
	        || !"SENIOR".equals(targetType)) {
	    benefitYn = "N";
	}

	/* Bean 생성 */
	ProductBean bean = new ProductBean();

	bean.setProductNo(productNo);
	bean.setAgencyNo(agencyNo);
	bean.setCategory(category.trim());
	bean.setTargetType(targetType);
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
	    	/* 처리 실패 시 새로 업로드한 파일 삭제 */
			if (pendingPhoto != null && pendingPhoto.exists()) pendingPhoto.delete();
	    	
	        response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
	        return;
	    }

	    /* 상품 수정 실패 시 신규 업로드 이미지 삭제 */
	    boolean updateSuccess = pmgr.updateProduct(bean);

	    if (!updateSuccess) {

	        if (pendingPhoto != null && pendingPhoto.exists()) {
	            pendingPhoto.delete();
	        }

	        out.println("<script>");
	        out.println("alert('상품 수정에 실패했습니다. 다시 시도해 주세요.');");
	        out.println("history.back();");
	        out.println("</script>");
	        return;
	    }

	}else {

	    /* 제품 등록 후 생성된 product_no 받기 */
	    productNo = pmgr.insertProduct(bean);

	    /* 제품 등록 실패 시 신규 업로드 파일 삭제 */
	    if (productNo <= 0) {
	        if (pendingPhoto != null && pendingPhoto.exists()) {
	            pendingPhoto.delete();
	        }

	        out.println("<script>");
	        out.println("alert('상품 등록에 실패했습니다. 다시 시도해 주세요.');");
	        out.println("history.back();");
	        out.println("</script>");
	        return;
	    }
	}

	/* 제품 사진 처리 (수정) */ 
	String photoOrigin = multi.getOriginalFileName("photo");
	String photoSaved = multi.getFilesystemName("photo");
	
	if (photoSaved != null && productNo > 0) {
	
	    File uploadedFile = new File(productDir, photoSaved);
	    String renamedName = UploadPath.savedName(photoOrigin);
	    File renamedFile = new File(productDir, renamedName);
	
	    /* 새 이미지 파일명 변경 */
	    if (!uploadedFile.renameTo(renamedFile)) {
	        uploadedFile.delete();
	
	        out.println("<script>");
	        out.println("alert('이미지 저장에 실패했습니다. 다시 시도해 주세요.');");
	        out.println("history.back();");
	        out.println("</script>");
	        return;
	    }
	
	    photoSaved = renamedName;
	
	    /* 기존 대표 사진 정보 조회 */
	    UploadFileBean oldFile = pmgr.getProductFile(productNo);
	
	    /* 새 대표 사진 정보 준비 */
	    UploadFileBean fileBean = new UploadFileBean();
	    fileBean.setTargetNo(productNo);
	    fileBean.setOriginName(photoOrigin);
	    fileBean.setSavedName(photoSaved);
	    fileBean.setFileSize((int) renamedFile.length());
	
	    /* DB에서 사진 정보 교체 */
	    boolean photoSuccess = pmgr.replaceProductFile(fileBean);
	
	    if (!photoSuccess) {
	
	        /* 새로 업로드한 이미지만 삭제 */
	        if (renamedFile.exists()) {
	            renamedFile.delete();
	        }
	
	        out.println("<script>");
	        out.println("alert('이미지 정보 저장에 실패했습니다.');");
	        out.println("history.back();");
	        out.println("</script>");
	        return;
	    }
	
	    /* 새 사진 정보 저장 성공 후 기존 파일 삭제 */
	    if (oldFile != null
	            && oldFile.getSavedName() != null
	            && !oldFile.getSavedName().equals(photoSaved)) {
	
	        File oldPhoto = new File(
	            productDir,
	            oldFile.getSavedName()
	        );
	
	        if (oldPhoto.exists()) {
	            oldPhoto.delete();
	        }
	    }
	}
	
	response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
%>
