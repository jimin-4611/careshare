<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.io.File" %>
<%@ page import="java.nio.file.Files" %>
<%@ page import="java.nio.file.StandardCopyOption" %>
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
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=0");
	return;
}

// 2. 물리 저장 폴더 경로 및 생성 (없으면 자동 생성)
String baseDir    = "C:/careshare/upload";
String tempDir    = baseDir + "/temp";
String profileDir = baseDir + "/profile";
String certDir    = baseDir + "/cert";

File dTemp    = new File(tempDir);
File dProfile = new File(profileDir);
File dCert    = new File(certDir);

if (!dTemp.exists())    dTemp.mkdirs();
if (!dProfile.exists()) dProfile.mkdirs();
if (!dCert.exists())    dCert.mkdirs();

int maxSize = 10 * 1024 * 1024; // 10MB
String enc  = "UTF-8";

MultipartRequest multi = null;
try {
	multi = new MultipartRequest(request, tempDir, maxSize, enc, new DefaultFileRenamePolicy());
} catch (Exception e) {
	e.printStackTrace();
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp?err=file");
	return;
}

// 3. 활동 지역 개수 검증 (CGV-01: 최대 3개 구)
String[] regions = multi.getParameterValues("region");
if (regions == null || regions.length == 0 || regions.length > 3) {
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp?err=region");
	return;
}

// 4. CaregiverBean 조립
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

// 요일 비트열 조립 (월화수목금토일 순서: 7자리 비트 문자열, 예: 월·수·금 -> 1010100)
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

// 금액 협의 가능 여부
cBean.setPayNego("Y".equals(multi.getParameter("pay_nego")) ? "Y" : "N");

// 5. CaregiverOptionBean 목록 조립
Vector<CaregiverOptionBean> optList = new Vector<CaregiverOptionBean>();

// 1) 돌봄 가능 대상 (TARGET)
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

// 2) 가능한 업무 (TASK)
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

// 3) 활동 지역 (REGION)
for (int i = 0; i < regions.length; i++) {
	CaregiverOptionBean opt = new CaregiverOptionBean();
	opt.setMemberId(memberId);
	opt.setKind("REGION");
	opt.setCodeValue(regions[i]);
	optList.addElement(opt);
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

// 5) 돌봄 경험 상황 태그 (EXP)
String[] exps = multi.getParameterValues("exp");
if (exps != null) {
	for (int i = 0; i < exps.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("EXP");
		opt.setTagCode(exps[i]);
		opt.setExpCount(0);
		optList.addElement(opt);
	}
}

// 6. 파일 분기 이동 및 UploadFileBean 조립
Vector<UploadFileBean> fileList = new Vector<UploadFileBean>();

// 1) 프로필 사진
String photoOrg   = multi.getOriginalFileName("photo");
String photoSaved = multi.getFilesystemName("photo");
if (photoSaved != null) {
	File src  = new File(tempDir, photoSaved);
	String newSavedName = memberId + "_profile_" + System.currentTimeMillis() + "_" + photoSaved;
	File dest = new File(profileDir, newSavedName);
	
	try {
		Files.move(src.toPath(), dest.toPath(), StandardCopyOption.REPLACE_EXISTING);
		UploadFileBean fBean = new UploadFileBean();
		fBean.setUseKind("PROFILE");
		fBean.setOriginName(photoOrg);
		fBean.setSavedName(newSavedName);
		fBean.setFileSize((int) dest.length());
		fileList.addElement(fBean);
	} catch (Exception e) {
		e.printStackTrace();
	}
}

// 2) 자격증 사본
String certOrg   = multi.getOriginalFileName("certFile");
String certSaved = multi.getFilesystemName("certFile");
if (certSaved != null) {
	File src  = new File(tempDir, certSaved);
	String newSavedName = memberId + "_cert_" + System.currentTimeMillis() + "_" + certSaved;
	File dest = new File(certDir, newSavedName);
	
	try {
		Files.move(src.toPath(), dest.toPath(), StandardCopyOption.REPLACE_EXISTING);
		UploadFileBean fBean = new UploadFileBean();
		fBean.setUseKind("CERT");
		fBean.setOriginName(certOrg);
		fBean.setSavedName(newSavedName);
		fBean.setFileSize((int) dest.length());
		fileList.addElement(fBean);
	} catch (Exception e) {
		e.printStackTrace();
	}
}

// 7. DB 인서트 실행
CaregiverMgr cMgr = new CaregiverMgr();
cMgr.insertCaregiver(cBean, optList, fileList);

// 8. 개발 규격 준수: 완료 후 메인(또는 마이페이지)으로 리다이렉트
response.sendRedirect(request.getContextPath() + "/index.jsp?msg=cgv_ok");
%>