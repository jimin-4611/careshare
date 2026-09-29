<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.io.File" %>
<%@ page import="java.util.Vector" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverOptionBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 3 처리 · 돌보미 등록 처리      담당 : 케어 ②
   기능 : CGV-01
   테이블 : caregiver, caregiver_option, upload_file
   ── Tomcat 10.1 환경이므로 cos-jakarta.jar 사용
   ── 파일은 웹 경로 밖 절대경로 C:/careshare/upload/ 에 저장
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");

// 1. 로그인 여부 확인
String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	out.println("<script>");
	out.println("alert('로그인이 필요한 서비스입니다.');");
	out.println("location.href = '" + request.getContextPath() + "/member/login.jsp';");
	out.println("</script>");
	return;
}

// 2. 파일 업로드 설정 (C:/careshare/upload/temp 폴더에 1차 수신 후 분기 저장)
String baseDir = "C:/careshare/upload";
String tempDir = baseDir + "/temp";
String profileDir = baseDir + "/profile";
String certDir = baseDir + "/cert";

File dTemp = new File(tempDir);
File dProfile = new File(profileDir);
File dCert = new File(certDir);

if (!dTemp.exists()) dTemp.mkdirs();
if (!dProfile.exists()) dProfile.mkdirs();
if (!dCert.exists()) dCert.mkdirs();

int maxSize = 10 * 1024 * 1024; // 최대 10MB
String enc = "UTF-8";

MultipartRequest multi = null;
try {
	multi = new MultipartRequest(request, tempDir, maxSize, enc, new DefaultFileRenamePolicy());
} catch (Exception e) {
	e.printStackTrace();
	out.println("<script>");
	out.println("alert('파일 업로드 중 오류가 발생했습니다. 파일 크기는 10MB 이하여야 합니다.');");
	out.println("history.back();");
	out.println("</script>");
	return;
}

// 3. 파라미터 수신 및 CaregiverBean 조립
CaregiverBean cBean = new CaregiverBean();
cBean.setMemberId(memberId);
cBean.setGender(multi.getParameter("gender"));
cBean.setAgeRange(multi.getParameter("age_range"));

int careerYear = 0;
try {
	String cYearStr = multi.getParameter("career_year");
	if (cYearStr != null && !"".equals(cYearStr.trim())) {
		careerYear = Integer.parseInt(cYearStr.trim());
	}
} catch (Exception e) {}
cBean.setCareerYear(careerYear);

cBean.setCareerText(multi.getParameter("career_text"));
cBean.setIntro(multi.getParameter("intro"));

// 요일 비트열 조립 (월화수목금토일 순서: 0~6 -> 7자리 비트 문자열, 예: 월·수·금 -> 1010100)
char[] bits = {'0', '0', '0', '0', '0', '0', '0'};
String[] days = multi.getParameterValues("day");
if (days != null) {
	for (int i = 0; i < days.length; i++) {
		try {
			int dayIdx = Integer.parseInt(days[i]);
			if (dayIdx >= 0 && dayIdx <= 6) {
				bits[dayIdx] = '1';
			}
		} catch (Exception e) {}
	}
}
cBean.setDayBit(new String(bits));

cBean.setStartTime(multi.getParameter("start_time"));
cBean.setEndTime(multi.getParameter("end_time"));

int pay = 0;
try {
	String payStr = multi.getParameter("pay");
	if (payStr != null && !"".equals(payStr.trim())) {
		pay = Integer.parseInt(payStr.trim());
	}
} catch (Exception e) {}
cBean.setPay(pay);

// 금액 협의 가능 여부 (체크 시 Y, 미체크 시 N)
String payNego = "Y".equals(multi.getParameter("pay_nego")) ? "Y" : "N";
cBean.setPayNego(payNego);

// 4. CaregiverOptionBean 목록 조립
Vector<CaregiverOptionBean> optList = new Vector<CaregiverOptionBean>();

// 1) 돌볼 수 있는 대상 (TARGET)
String[] targets = multi.getParameterValues("target");
if (targets != null) {
	for (int i = 0; i < targets.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("TARGET");
		opt.setCodeValue(targets[i]);
		optList.addElement(opt);
	}
}

// 2) 할 수 있는 일 (TASK - 추천 점수를 위해 한글 명칭 저장)
String[] tasks = multi.getParameterValues("task");
if (tasks != null) {
	for (int i = 0; i < tasks.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("TASK");
		opt.setCodeValue(tasks[i]);
		optList.addElement(opt);
	}
}

// 3) 활동 지역 (REGION - 3개 이상 선택 가능하도록 모두 담음)
String[] regions = multi.getParameterValues("region");
if (regions != null) {
	for (int i = 0; i < regions.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("REGION");
		opt.setCodeValue(regions[i]);
		optList.addElement(opt);
	}
}

// 4) 보유 자격 (CERT)
String[] certs = multi.getParameterValues("cert");
if (certs != null) {
	for (int i = 0; i < certs.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("CERT");
		opt.setCodeValue(certs[i]);
		optList.addElement(opt);
	}
}

// 5) 돌봄 경험 상황 태그 (EXP - tag_code로 외래키 저장)
String[] exps = multi.getParameterValues("exp");
if (exps != null) {
	for (int i = 0; i < exps.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("EXP");
		opt.setTagCode(exps[i]);
		opt.setExpCount(0); // 직접 등록분 초기 완료 횟수는 0
		optList.addElement(opt);
	}
}

// 5. 파일 처리 및 UploadFileBean 조립
Vector<UploadFileBean> fileList = new Vector<UploadFileBean>();

// 1) 프로필 사진 (PROFILE)
String photoOrg = multi.getOriginalFileName("photo");
String photoSaved = multi.getFilesystemName("photo");
if (photoSaved != null) {
	File src = new File(tempDir, photoSaved);
	// 파일명 앞에 memberId를 확실하게 붙여서 중복 방지 및 식별 가능하게 만듦
	String newSavedName = memberId + "_profile_" + System.currentTimeMillis() + "_" + photoSaved;
	File dest = new File(profileDir, newSavedName);
	src.renameTo(dest);

	UploadFileBean fBean = new UploadFileBean();
	fBean.setUseKind("PROFILE");
	fBean.setOriginName(photoOrg);
	fBean.setSavedName(newSavedName);
	fBean.setFileSize((int) dest.length());
	fileList.addElement(fBean);
}

// 2) 자격증 사본 (CERT)
String certOrg = multi.getOriginalFileName("certFile");
String certSaved = multi.getFilesystemName("certFile");
if (certSaved != null) {
	File src = new File(tempDir, certSaved);
	String newSavedName = System.currentTimeMillis() + "_cert_" + certSaved;
	File dest = new File(certDir, newSavedName);
	src.renameTo(dest);

	UploadFileBean fBean = new UploadFileBean();
	fBean.setUseKind("CERT");
	fBean.setOriginName(certOrg);
	fBean.setSavedName(newSavedName);
	fBean.setFileSize((int) dest.length());
	fileList.addElement(fBean);
}

// 6. DB 트랜잭션 실행
CaregiverMgr cMgr = new CaregiverMgr();
cMgr.insertCaregiver(cBean, optList, fileList);
%>
<script>
alert('돌보미 등록 신청이 완료되었습니다.\n관리자 승인 후 추천 대상이 되며 활동이 가능합니다.');
location.href = '<%=request.getContextPath()%>/index.jsp';
</script>