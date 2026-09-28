<%@page import="java.io.File"%>
<%@page import="java.io.FileInputStream"%>
<%@page import="careshare.common.MemberBean"%>
<%@page import="careshare.common.MemberMgr"%>
<%@page import="careshare.share.AgencyBean"%>
<%@page import="careshare.share.AgencyMgr"%>
<%@page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy"%>
<%@page import="com.oreilly.servlet.MultipartRequest"%>
<%@page contentType="text/html; charset=UTF-8"%>
<%!
	private boolean hasAllowedExtension(String fileName) {
		if(fileName == null) return false;
		String lowerName = fileName.toLowerCase();
		return lowerName.endsWith(".pdf") || lowerName.endsWith(".jpg")
				|| lowerName.endsWith(".jpeg") || lowerName.endsWith(".png");
	}

	private boolean hasAllowedSignature(File file, String fileName) {
		FileInputStream input = null;
		byte[] header = new byte[8];
		int length = 0;
		try {
			input = new FileInputStream(file);
			length = input.read(header);
			String lowerName = fileName.toLowerCase();

			if(lowerName.endsWith(".pdf")) {
				return length >= 4 && header[0] == 0x25 && header[1] == 0x50
						&& header[2] == 0x44 && header[3] == 0x46;
			}
			if(lowerName.endsWith(".jpg") || lowerName.endsWith(".jpeg")) {
				return length >= 3 && (header[0] & 0xff) == 0xff
						&& (header[1] & 0xff) == 0xd8 && (header[2] & 0xff) == 0xff;
			}
			if(lowerName.endsWith(".png")) {
				return length >= 8 && (header[0] & 0xff) == 0x89 && header[1] == 0x50
						&& header[2] == 0x4e && header[3] == 0x47
						&& header[4] == 0x0d && header[5] == 0x0a
						&& header[6] == 0x1a && header[7] == 0x0a;
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			if(input != null) {
				try {
					input.close();
				} catch (Exception e) {
					e.printStackTrace();
				}
			}
		}
		return false;
	}

	private boolean hasAllowedContentType(String contentType) {
		return "application/pdf".equals(contentType)
				|| "image/jpeg".equals(contentType)
				|| "image/pjpeg".equals(contentType)
				|| "image/png".equals(contentType);
	}

	private void deleteUpload(File file) {
		if(file != null && file.exists() && !file.delete()) {
			System.err.println("임시 업로드 파일을 삭제하지 못했습니다: " + file.getAbsolutePath());
		}
	}

	private String escapeJavaScript(String value) {
		if(value == null) return "";
		return value.replace("\\", "\\\\").replace("\"", "\\\"")
				.replace("\r", "").replace("\n", "\\n");
	}
%>
<%
	request.setCharacterEncoding("UTF-8");

	String memberId = (String)session.getAttribute("idKey");
	if(memberId == null) {
		response.sendRedirect(request.getContextPath() + "/member/login.jsp");
		return;
	}

	MemberMgr memberMgr = new MemberMgr();
	MemberBean member = memberMgr.getMember(memberId);
	if(member == null || !"AGENCY".equals(member.getMemberType())
			|| !"ACTIVE".equals(member.getStatus())) {
		response.sendError(HttpServletResponse.SC_FORBIDDEN,
				"기관 회원만 기관 가입을 신청할 수 있습니다.");
		return;
	}

	AgencyMgr mgr = new AgencyMgr();
	try {
		if(mgr.getAgencyByMemberId(memberId) != null) {
			response.sendError(HttpServletResponse.SC_CONFLICT,
					"이미 기관 가입 신청 이력이 있습니다.");
			return;
		}
	} catch (RuntimeException e) {
		throw new ServletException("기관 신청 이력을 확인하지 못했습니다.", e);
	}

	String savePath = application.getRealPath("/upload");
	if(savePath == null) {
		response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
				"업로드 경로를 확인할 수 없습니다.");
		return;
	}

	File uploadDir = new File(savePath);
	if(!uploadDir.exists() && !uploadDir.mkdirs()) {
		response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
				"업로드 폴더를 준비하지 못했습니다.");
		return;
	}

	MultipartRequest multi = null;
	try {
		int maxRequestSize = 6 * 1024 * 1024;
		multi = new MultipartRequest(request, savePath, maxRequestSize, "UTF-8",
				new DefaultFileRenamePolicy());
	} catch (Exception e) {
%>
<script>
	alert("업로드 파일을 포함한 요청 크기는 6MB를 넘을 수 없습니다.");
	location.href = "<%=request.getContextPath()%>/share/agencyJoin";
</script>
<%
		return;
	}

	String agencyType = multi.getParameter("agency_type");
	String errorMessage = null;
	File bizFile = multi.getFile("bizFile");
	String bizFileOriginName = multi.getOriginalFileName("bizFile");
	String bizFileContentType = multi.getContentType("bizFile");

	if(!"PUBLIC".equals(agencyType)
			&& !"BRANCH".equals(agencyType)
			&& !"RENTAL".equals(agencyType)) {
		errorMessage = "기관 유형을 선택해 주세요.";
	}

	if(errorMessage == null && "RENTAL".equals(agencyType)) {
		if(bizFile == null || bizFileOriginName == null || !bizFile.exists()
				|| bizFile.length() == 0) {
			errorMessage = "사업자등록증 사본을 첨부해 주세요.";
		} else if(bizFile.length() > 5 * 1024 * 1024) {
			errorMessage = "사업자등록증 파일은 5MB 이하만 첨부할 수 있습니다.";
		} else if(!hasAllowedExtension(bizFileOriginName)
				|| !hasAllowedContentType(bizFileContentType)
				|| !hasAllowedSignature(bizFile, bizFileOriginName)) {
			errorMessage = "사업자등록증은 PDF, JPG, PNG 파일만 첨부할 수 있습니다.";
		}
	} else if(errorMessage == null && bizFile != null) {
		errorMessage = "사업자등록증은 일반 렌탈 업체만 첨부할 수 있습니다.";
	}

	String phone = multi.getParameter("phone");
	String zipcode = multi.getParameter("zipcode");
	String addr1 = multi.getParameter("addr1");
	String addr2 = multi.getParameter("addr2");
	String intro = multi.getParameter("intro");
	String openTimeValue = multi.getParameter("open_time");
	String closeTimeValue = multi.getParameter("close_time");
	String gu = "";
	String dayText = "";
	String commonOpenTime = "";
	AgencyBean commonBean = null;

	if(errorMessage == null) {
		phone = phone == null ? "" : phone.trim();
		zipcode = zipcode == null ? "" : zipcode.trim();
		addr1 = addr1 == null ? "" : addr1.trim();
		addr2 = addr2 == null ? "" : addr2.trim();
		intro = intro == null ? "" : intro.trim();

		if(phone.isEmpty() || zipcode.isEmpty() || addr1.isEmpty()) {
			errorMessage = "연락처와 기관 주소를 모두 입력해 주세요.";
		} else if(phone.length() > 20 || !phone.matches("[0-9-]+")
				|| phone.replaceAll("[^0-9]", "").length() < 7) {
			errorMessage = "연락처를 올바르게 입력해 주세요.";
		} else if(!zipcode.matches("[0-9]{5}")) {
			errorMessage = "우편번호 5자리를 정확히 입력해 주세요.";
		} else if(addr1.length() > 100 || addr2.length() > 100) {
			errorMessage = "기관 주소는 각 항목을 100자 이내로 입력해 주세요.";
		} else if(intro.length() > 16000) {
			errorMessage = "기관 소개가 너무 깁니다.";
		}
	}

	if(errorMessage == null) {
		String[] busanAreas = {"강서구","금정구","기장군","남구","동구","동래구","부산진구",
				"북구","사상구","사하구","서구","수영구","연제구","영도구","중구","해운대구"};
		for(int i = 0; i < busanAreas.length; i++) {
			if(addr1.contains(busanAreas[i])) {
				gu = busanAreas[i];
				break;
			}
		}
		if(gu.isEmpty()) {
			errorMessage = "부산광역시 안의 기관 주소를 입력해 주세요.";
		}
	}

	if(errorMessage == null) {
		String[] selectedDays = multi.getParameterValues("day");
		String[] dayNames = {"월","화","수","목","금","토","일"};
		boolean[] dayChecked = new boolean[dayNames.length];
		boolean invalidDay = false;

		if(selectedDays != null) {
			for(int i = 0; i < selectedDays.length; i++) {
				try {
					int dayIndex = Integer.parseInt(selectedDays[i]);
					if(dayIndex < 0 || dayIndex >= dayNames.length) {
						invalidDay = true;
					} else {
						dayChecked[dayIndex] = true;
					}
				} catch (NumberFormatException e) {
					invalidDay = true;
				}
			}
		}

		for(int i = 0; i < dayChecked.length; i++) {
			if(dayChecked[i]) {
				if(!dayText.isEmpty()) dayText += "·";
				dayText += dayNames[i];
			}
		}

		if(invalidDay || dayText.isEmpty()) {
			errorMessage = "운영 요일을 하나 이상 올바르게 선택해 주세요.";
		} else if(openTimeValue == null || closeTimeValue == null
				|| !openTimeValue.matches("([01][0-9]|2[0-3]):(00|30):00")
				|| !closeTimeValue.matches("([01][0-9]|2[0-3]):(00|30):00")) {
			errorMessage = "운영 시간을 30분 단위로 올바르게 선택해 주세요.";
		} else {
			commonOpenTime = dayText + " " + openTimeValue + " ~ " + closeTimeValue;
		}
	}

	if(errorMessage == null) {
		commonBean = new AgencyBean();
		commonBean.setZipcode(zipcode);
		commonBean.setAddr1(addr1);
		commonBean.setAddr2(addr2);
		commonBean.setGu(gu);
		commonBean.setPhone(phone);
		commonBean.setOpenTime(commonOpenTime);
		commonBean.setIntro(intro);
	}

	if(errorMessage == null && ("PUBLIC".equals(agencyType) || "BRANCH".equals(agencyType))) {
		String agencyNoValue = multi.getParameter("agency_no");
		int agencyNo = 0;
		AgencyBean selectedAgency = null;

		try {
			agencyNo = Integer.parseInt(agencyNoValue);
		} catch (Exception e) {
			errorMessage = "기관을 선택해 주세요.";
		}

		if(errorMessage == null && "PUBLIC".equals(agencyType)) {
			selectedAgency = mgr.getAvailableAgency(agencyNo, "PUBLIC");
			if(selectedAgency == null) {
				errorMessage = "이미 신청되었거나 선택할 수 없는 공공기관입니다.";
			}
		}

		if(errorMessage == null && "BRANCH".equals(agencyType)) {
			String agencyCode = multi.getParameter("agency_code");
			String branchAgencyName = multi.getParameter("branch_agency_name");

			if(agencyCode == null || agencyCode.trim().isEmpty()
					|| branchAgencyName == null || branchAgencyName.trim().isEmpty()) {
				errorMessage = "지정 사업소의 기관 코드와 기관명을 입력해 주세요.";
			} else if(agencyCode.trim().length() > 30
					|| branchAgencyName.trim().length() > 100) {
				errorMessage = "지정 사업소 확인 정보를 정해진 길이 이내로 입력해 주세요.";
			} else {
				selectedAgency = mgr.verifyBranch(agencyNo, agencyCode,
						branchAgencyName, addr1);
				if(selectedAgency == null) {
					errorMessage = "기관 코드, 기관명 또는 주소가 사전 등록 정보와 일치하지 않습니다.";
				}
			}
		}

		if(errorMessage == null) {
			try {
				mgr.applyAgency(agencyNo, memberId, commonBean);
				AgencyBean appliedAgency = mgr.getAgencyByMemberId(memberId);
				if(appliedAgency == null || appliedAgency.getAgencyNo() != agencyNo
						|| !agencyType.equals(appliedAgency.getAgencyType())) {
					errorMessage = "기관 신청 처리 중 다른 신청이 먼저 완료되었습니다.";
				}
			} catch (RuntimeException e) {
				errorMessage = "기관 신청을 저장하지 못했습니다. 다시 확인해 주세요.";
			}
		}
	}

	if(errorMessage == null && "RENTAL".equals(agencyType)) {
		String agencyName = multi.getParameter("agency_name");
		String bizNo = multi.getParameter("biz_no");
		String normalizedBizNo = bizNo == null ? "" : bizNo.replaceAll("[^0-9]", "");

		if(agencyName == null || agencyName.trim().isEmpty()
				|| bizNo == null || bizNo.trim().isEmpty()) {
			errorMessage = "업체명과 사업자등록번호를 모두 입력해 주세요.";
		} else if(agencyName.trim().length() > 100) {
			errorMessage = "업체명은 100자 이내로 입력해 주세요.";
		} else if(!bizNo.trim().matches("[0-9]{3}-?[0-9]{2}-?[0-9]{5}")
				|| !normalizedBizNo.matches("[0-9]{10}")) {
			errorMessage = "사업자등록번호 10자리를 정확히 입력해 주세요.";
		} else if(mgr.verifyRental(normalizedBizNo) != null) {
			errorMessage = "이미 가입 신청된 사업자등록번호입니다.";
		}

		if(errorMessage == null) {
			commonBean.setMemberId(memberId);
			commonBean.setAgencyName(agencyName.trim());
			commonBean.setAgencyType("RENTAL");
			commonBean.setBizNo(normalizedBizNo);

			try {
				mgr.insertRentalAgency(commonBean);
				AgencyBean appliedAgency = mgr.getAgencyByMemberId(memberId);
				String savedBizNo = appliedAgency == null || appliedAgency.getBizNo() == null
						? "" : appliedAgency.getBizNo().replaceAll("[^0-9]", "");
				if(appliedAgency == null || !"RENTAL".equals(appliedAgency.getAgencyType())
						|| !normalizedBizNo.equals(savedBizNo)) {
					errorMessage = "기관 가입 신청을 저장하지 못했습니다.";
				}
			} catch (RuntimeException e) {
				errorMessage = "이미 신청된 회원이거나 사업자등록번호입니다.";
			}
		}
	}

	if(errorMessage != null) {
		deleteUpload(bizFile);
%>
<script>
	alert("<%=escapeJavaScript(errorMessage)%>");
	location.href = "<%=request.getContextPath()%>/share/agencyJoin";
</script>
<%
		return;
	}
%>
<script>
	alert("기관 가입 신청이 완료되었습니다. 관리자 승인을 기다려 주세요.");
	location.href = "<%=request.getContextPath()%>/";
</script>
