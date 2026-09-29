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
		// 업로드 파일명이 허용된 확장자로 끝나는지 확인해 파일 형식 검사의 첫 단계로 사용한다.
		if(fileName == null) return false;
		String lowerName = fileName.toLowerCase();
		return lowerName.endsWith(".pdf") || lowerName.endsWith(".jpg")
				|| lowerName.endsWith(".jpeg") || lowerName.endsWith(".png");
	}

	private boolean hasAllowedSignature(File file, String fileName) {
		// 파일 확장자만 믿지 않고 실제 파일 헤더를 읽어 PDF·JPG·PNG 형식인지 다시 확인한다.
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
			// 파일 헤더를 읽는 중 문제가 생기면 안전하게 유효하지 않은 파일로 처리한다.
			e.printStackTrace();
		} finally {
			// 파일 형식 확인이 끝나면 열어 둔 입력 스트림을 닫아 파일 자원을 정리한다.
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
		// 브라우저가 전달한 MIME 타입도 허용된 문서·이미지 형식인지 확인한다.
		return "application/pdf".equals(contentType)
				|| "image/jpeg".equals(contentType)
				|| "image/pjpeg".equals(contentType)
				|| "image/png".equals(contentType);
	}

	private void deleteUpload(File file) {
		// 유효성 검사에 실패한 업로드 파일이 있으면 서버에 남지 않도록 삭제한다.
		if(file != null && file.exists() && !file.delete()) {
			System.err.println("임시 업로드 파일을 삭제하지 못했습니다: " + file.getAbsolutePath());
		}
	}

	private String escapeJavaScript(String value) {
		// 오류 메시지를 JavaScript 문자열에 넣을 때 특수문자로 인해 스크립트가 깨지지 않게 변환한다.
		if(value == null) return "";
		return value.replace("\\", "\\\\").replace("\"", "\\\"")
				.replace("\r", "").replace("\n", "\\n");
	}
%>
<%
	// 요청 인코딩을 지정한 뒤 세션의 회원 ID를 확인하여 로그인한 사용자만 처리한다.
	request.setCharacterEncoding("UTF-8");

	String memberId = (String)session.getAttribute("idKey");
	if(memberId == null) {
		// 로그인 정보가 없으면 기관 가입 처리 대신 로그인 화면으로 이동하고 이후 코드를 실행하지 않는다.
		response.sendRedirect(request.getContextPath() + "/member/login.jsp");
		return;
	}

	MemberMgr memberMgr = new MemberMgr();
	MemberBean member = memberMgr.getMember(memberId);
	if(member == null || !"AGENCY".equals(member.getMemberType())
			|| !"ACTIVE".equals(member.getStatus())) {
		// 회원 정보가 없거나 기관 회원·활성 상태가 아니면 서버에서 권한을 다시 확인해 처리를 차단한다.
		response.sendError(HttpServletResponse.SC_FORBIDDEN,
				"기관 회원만 기관 가입을 신청할 수 있습니다.");
		return;
	}

	AgencyMgr mgr = new AgencyMgr();
	try {
		// 이미 연결된 기관 신청이 있는지 먼저 확인하여 같은 회원의 중복 신청을 방지한다.
		if(mgr.getAgencyByMemberId(memberId) != null) {
			response.sendError(HttpServletResponse.SC_CONFLICT,
					"이미 기관 가입 신청 이력이 있습니다.");
			return;
		}
	} catch (RuntimeException e) {
		// 기존 신청 이력 조회 실패는 화면 처리 실패로 변환하여 웹 컨테이너에 전달한다.
		throw new ServletException("기관 신청 이력을 확인하지 못했습니다.", e);
	}

	String savePath = application.getRealPath("/upload");
	if(savePath == null) {
		// 실제 업로드 경로를 얻지 못하면 파일을 안전하게 저장할 수 없으므로 서버 오류를 반환한다.
		response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
				"업로드 경로를 확인할 수 없습니다.");
		return;
	}

	File uploadDir = new File(savePath);
	if(!uploadDir.exists() && !uploadDir.mkdirs()) {
		// 업로드 폴더가 없을 때 생성하고, 생성에 실패하면 파일 처리 자체를 중단한다.
		response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR,
				"업로드 폴더를 준비하지 못했습니다.");
		return;
	}

	MultipartRequest multi = null;
	try {
		// multipart 요청을 파싱하면서 업로드 파일을 지정된 폴더에 저장하고 요청 파라미터를 읽을 준비를 한다.
		int maxRequestSize = 6 * 1024 * 1024;
		multi = new MultipartRequest(request, savePath, maxRequestSize, "UTF-8",
				new DefaultFileRenamePolicy());
	} catch (Exception e) {
		// 요청 크기 초과나 multipart 파싱 실패 시 가입 화면으로 돌아가 다시 입력하도록 한다.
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

	// 기관 유형과 업로드 파일 조건을 먼저 검사해 이후 분기에서 사용할 요청값의 기본 유효성을 확인한다.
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
		// 주소·연락처·기관 소개를 정리한 뒤 필수값, 길이, 형식 오류를 순서대로 검사한다.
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
		// 기관 주소에 부산의 행정구가 포함되는지 찾아 기관의 구 정보를 만든다.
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
		// 선택한 운영 요일과 운영 시간을 검증한 뒤 DB에 저장할 하나의 문자열로 조합한다.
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
		// 앞에서 검증한 공통 기관 정보를 AgencyBean에 저장해 PUBLIC·BRANCH·RENTAL 처리에서 함께 사용한다.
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
		// 사전 등록 기관 유형은 선택한 기관 번호를 확인한 뒤 유형별 추가 검증을 수행한다.
		String agencyNoValue = multi.getParameter("agency_no");
		int agencyNo = 0;
		AgencyBean selectedAgency = null;

		try {
			// 문자열로 전달된 기관 번호를 숫자로 변환해 DB 조회에 사용할 값으로 만든다.
			agencyNo = Integer.parseInt(agencyNoValue);
		} catch (Exception e) {
			errorMessage = "기관을 선택해 주세요.";
		}

		if(errorMessage == null && "PUBLIC".equals(agencyType)) {
			// 공공기관은 기관 번호와 유형, 미배정 상태가 모두 맞는지 AgencyMgr에서 확인한다.
			selectedAgency = mgr.getAvailableAgency(agencyNo, "PUBLIC");
			if(selectedAgency == null) {
				errorMessage = "이미 신청되었거나 선택할 수 없는 공공기관입니다.";
			}
		}

		if(errorMessage == null && "BRANCH".equals(agencyType)) {
			// 지정 사업소는 사용자가 입력한 기관 코드·기관명·주소를 사전 등록 정보와 대조한다.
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
				// 검증이 끝난 사전 등록 기관을 회원과 연결하고, 저장 결과를 다시 조회해 신청 내용을 확인한다.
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
		// 일반 렌탈 업체는 업체명과 사업자등록번호를 받아 신규 기관 등록 흐름으로 처리한다.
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
			// 렌탈 기관 저장 전에 회원 ID와 업체 정보를 공통 AgencyBean에 추가한다.
			commonBean.setMemberId(memberId);
			commonBean.setAgencyName(agencyName.trim());
			commonBean.setAgencyType("RENTAL");
			commonBean.setBizNo(normalizedBizNo);

			try {
				// 사업자등록번호 중복 및 회원 조건을 포함한 INSERT를 AgencyMgr에 요청하고 저장 결과를 재확인한다.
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
		// 어느 단계에서든 오류가 있으면 저장된 업로드 파일을 삭제하고 가입 화면으로 돌아간다.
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
