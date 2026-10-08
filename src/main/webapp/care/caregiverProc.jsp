<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.io.File" %>
<%@ page import="java.nio.file.Files" %>
<%@ page import="java.nio.file.StandardCopyOption" %>
<%@ page import="java.util.Arrays" %>
<%@ page import="java.util.Enumeration" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Vector" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverOptionBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.care.RecommendMgr" %>
<%@ page import="careshare.common.TagBean" %>
<%@ page import="careshare.common.TagMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.common.UploadPath" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 3 처리 · 돌보미 등록 처리      담당 : 케어 ②
   기능 : CGV-01
   테이블 : caregiver, caregiver_option, upload_file
   ── Tomcat 10.1 환경이므로 cos-jakarta.jar 사용
   ── 파일은 웹 경로 밖 절대경로(UploadPath)에 저장한다. 자격증(CERT)은 관리자만 본다.
   ── 화면에서 한 검사를 여기서 한 번 더 한다. 화면 검사는 건너뛸 수 있다.
   ── 반려(REJECTED)된 돌보미가 다시 내면 새로 넣지 않고 고쳐서 승인 대기로 되돌린다.
   ── mode=edit 이면 승인 대기·승인된 돌보미의 프로필 고치기(CGV-03)다. 승인 상태는 바뀌지 않고,
      이 돌보미가 들어 있던 요청서의 추천을 다시 계산한다.
   ════════════════════════════════════════════════════════════════ */

// 1. 로그인 · 회원 유형 확인 — 돌보미로 가입한 사람만 등록할 수 있다
String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=0");
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 2. 이미 등록한 사람인지 확인 — 승인 대기·승인된 사람은 다시 넣을 수 없다 (반려만 재신청)
CaregiverMgr cMgr = new CaregiverMgr();
CaregiverBean old = cMgr.getCaregiver(memberId);
boolean reapply = false;
boolean edit = false;
if (old != null) {
	if ("REJECTED".equals(old.getApproveStatus())) {
		reapply = true;
	} else {
		edit = true;        // 처음 등록이 아니면 고치기만 된다. 진짜로 고치는 요청인지는 파일을 받은 뒤(mode) 본다
	}
}

// 3. 저장 폴더 준비 (없으면 만든다)
String tempDir = UploadPath.ROOT + "/temp";
new File(tempDir).mkdirs();
new File(UploadPath.PROFILE).mkdirs();
new File(UploadPath.CERT).mkdirs();

// 4. 파일 받기 — 파일 하나 5MB 까지이므로 요청 전체는 10MB 로 막는다
MultipartRequest multi = null;
try {
	multi = new MultipartRequest(request, tempDir, UploadPath.MAX_SIZE * 2, "UTF-8", new DefaultFileRenamePolicy());
} catch (Exception e) {
	e.printStackTrace();
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp?err=file");
	return;
}

// 고치기는 화면이 mode=edit 를 보낸 경우만 인정한다. 그렇지 않은데 이미 낸 사람이면 안내 화면으로 돌려보낸다
if (edit && !"edit".equals(multi.getParameter("mode"))) {
	Enumeration tmpNames = multi.getFileNames();
	while (tmpNames.hasMoreElements()) {
		File tmp = multi.getFile((String) tmpNames.nextElement());
		if (tmp != null) tmp.delete();
	}
	response.sendRedirect(request.getContextPath() + ("PENDING".equals(old.getApproveStatus())
	                      ? "/index.jsp?approve=PENDING" : "/care/caregiverMypage.jsp"));
	return;
}

// 5. 검사 — 걸리는 것이 있으면 err 에 이유를 담고, 맨 끝에서 임시 파일을 지우고 화면으로 돌려보낸다
String err = null;

// 허용하는 값 (화면의 선택지와 같아야 한다. 요청을 고쳐서 다른 값을 보내는 것을 막는다)
List<String> okTarget = Arrays.asList("SENIOR", "DISABLED", "INFANT", "ETC");
List<String> okCert   = Arrays.asList("CARE", "NURSE", "SOCIAL", "DEMENTIA", "ETC");
List<String> okAge    = Arrays.asList("20대", "30대", "40대", "50대", "60대 이상");
List<String> okTask   = Arrays.asList("식사 보조", "병원 동행", "투약 확인", "이동·외출 보조", "목욕·위생 보조",
                                      "말벗·산책", "의사소통 보조", "간단한 가사", "야간 돌봄",
                                      "수유·이유식 보조", "등하원·외출 보조", "놀이·학습 보조", "기타");
List<String> okRegion = Arrays.asList("강서구", "금정구", "기장군", "남구", "동구", "동래구", "부산진구", "북구",
                                      "사상구", "사하구", "서구", "수영구", "연제구", "영도구", "중구", "해운대구");

String[] targets = multi.getParameterValues("target");
String[] tasks   = multi.getParameterValues("task");
String[] regions = multi.getParameterValues("region");
String[] certs   = multi.getParameterValues("cert");
String[] exps    = multi.getParameterValues("exp");
String[] days    = multi.getParameterValues("day");

String gender   = multi.getParameter("gender");
String ageRange = multi.getParameter("age_range");
String startTime = multi.getParameter("start_time");
String endTime   = multi.getParameter("end_time");
String careerText = multi.getParameter("career_text");
String intro      = multi.getParameter("intro");
String targetEtc = multi.getParameter("target_etc");
String taskEtc   = multi.getParameter("task_etc");
String certEtc   = multi.getParameter("cert_etc");
if (careerText == null) careerText = "";
if (intro == null)      intro = "";
if (targetEtc == null)  targetEtc = "";
if (taskEtc == null)    taskEtc = "";
if (certEtc == null)    certEtc = "";
careerText = careerText.trim();
intro      = intro.trim();
targetEtc  = targetEtc.trim();
taskEtc    = taskEtc.trim();
certEtc    = certEtc.trim();

if (!edit && !"M".equals(gender) && !"F".equals(gender)) err = "gender";
if (err == null && !edit && !okAge.contains(ageRange)) err = "age";

// 돌볼 수 있는 대상 · 할 수 있는 일 — 하나 이상, 정해진 값만
if (err == null && (targets == null || targets.length == 0)) err = "target";
for (int i = 0; err == null && targets != null && i < targets.length; i++) {
	if (!okTarget.contains(targets[i])) err = "target";
}
if (err == null && (tasks == null || tasks.length == 0)) err = "task";
for (int i = 0; err == null && tasks != null && i < tasks.length; i++) {
	if (!okTask.contains(tasks[i])) err = "task";
}

// 그 밖(기타)을 골랐으면 직접 입력이 있어야 한다 (etc_text 는 50자)
if (err == null && Arrays.asList(targets).contains("ETC") && (targetEtc.length() == 0 || targetEtc.length() > 50)) err = "etc";
if (err == null && Arrays.asList(tasks).contains("기타") && (taskEtc.length() == 0 || taskEtc.length() > 50)) err = "etc";
if (err == null && certs != null && Arrays.asList(certs).contains("ETC") && (certEtc.length() == 0 || certEtc.length() > 50)) err = "etc";
for (int i = 0; err == null && certs != null && i < certs.length; i++) {
	if (!okCert.contains(certs[i])) err = "cert";
}

// 활동 지역 — 부산 16개 구·군 중 1~3개 (CGV-01)
if (err == null && (regions == null || regions.length == 0 || regions.length > 3)) err = "region";
for (int i = 0; err == null && regions != null && i < regions.length; i++) {
	if (!okRegion.contains(regions[i])) err = "region";
}

// 요일 비트열 — 월화수목금토일 순서 7자리. 예 : 월·수·금 → 1010100
char[] bits = {'0', '0', '0', '0', '0', '0', '0'};
if (days != null) {
	for (int i = 0; i < days.length; i++) {
		try {
			int dayIdx = Integer.parseInt(days[i]);
			if (dayIdx >= 0 && dayIdx <= 6) bits[dayIdx] = '1';
		} catch (Exception e) {}
	}
}
String dayBit = new String(bits);
if (err == null && "0000000".equals(dayBit)) err = "day";

// 시각 — 30분 단위 TIME. 끝이 시작보다 이르면 자정을 넘는 것(야간 돌봄)이므로 같을 때만 막는다.
// 같으면 24시간 근무가 되므로 받지 않는다 (최대 23시간 30분)
if (err == null) {
	boolean okTime = startTime != null && endTime != null
	              && startTime.matches("([01][0-9]|2[0-3]):(00|30):00")
	              && endTime.matches("([01][0-9]|2[0-3]):(00|30):00");
	if (!okTime || startTime.equals(endTime)) err = "time";
}

// 경력 · 금액
int careerYear = 0;
try {
	String cYearStr = multi.getParameter("career_year");
	if (cYearStr != null && !"".equals(cYearStr.trim())) careerYear = Integer.parseInt(cYearStr.trim());
} catch (Exception e) { err = (err == null) ? "career" : err; }
if (err == null && (careerYear < 0 || careerYear > 50)) err = "career";
if (err == null && careerText.length() > 500) err = "career";

int pay = 0;
try {
	String payStr = multi.getParameter("pay");
	if (payStr != null && !"".equals(payStr.trim())) pay = Integer.parseInt(payStr.trim());
} catch (Exception e) { err = (err == null) ? "pay" : err; }
String payNego = "Y".equals(multi.getParameter("pay_nego")) ? "Y" : "N";
// 금액은 0 ~ 1,000,000원, 10원 단위. 안 적었다면 협의 가능이어야 한다
if (err == null && (pay < 0 || pay > 1000000 || pay % 10 != 0 || (pay == 0 && !"Y".equals(payNego)))) err = "pay";

// 동의 두 가지 — 입력 사실 확인, 신뢰 등급 규칙 확인
if (err == null && !edit && (!"Y".equals(multi.getParameter("agree1")) || !"Y".equals(multi.getParameter("agree2")))) err = "agree";

// 경험 상황 태그 — 관리자가 등록한 태그 코드만
if (edit) exps = null;        // 고칠 때 경험 태그는 건드리지 않는다. 매칭이 끝날 때마다 쌓인 값이 있다
if (err == null && exps != null) {
	Vector<TagBean> sitTags = new TagMgr().listTag("SITUATION");
	for (int i = 0; err == null && i < exps.length; i++) {
		boolean found = false;
		for (int k = 0; k < sitTags.size(); k++) {
			if (sitTags.get(k).getTagCode().equals(exps[i])) { found = true; break; }
		}
		if (!found) err = "exp";
	}
}

// 파일 — 이미지·PDF 만, 한 개 5MB 까지
String photoOrg   = multi.getOriginalFileName("photo");
String photoSaved = multi.getFilesystemName("photo");
String certOrg    = multi.getOriginalFileName("certFile");
String certSaved  = multi.getFilesystemName("certFile");
if (err == null && photoSaved != null) {
	File f = new File(tempDir, photoSaved);
	String ext = photoSaved.substring(photoSaved.lastIndexOf('.') + 1).toLowerCase();
	if (!Arrays.asList("jpg", "jpeg", "png", "gif", "webp").contains(ext) || f.length() > UploadPath.MAX_SIZE) err = "photo";
}
if (err == null && certSaved != null) {
	File f = new File(tempDir, certSaved);
	String ext = certSaved.substring(certSaved.lastIndexOf('.') + 1).toLowerCase();
	if (!Arrays.asList("jpg", "jpeg", "png", "gif", "webp", "pdf").contains(ext) || f.length() > UploadPath.MAX_SIZE) err = "certfile";
}
// 자격을 가졌다면 자격증 사본이 있어야 한다. 재신청이면 지난번에 올린 것으로 갈음한다
boolean hasCert = certs != null && certs.length > 0;
if (err == null && hasCert && certSaved == null && !((reapply || edit) && cMgr.hasFile(memberId, "CERT"))) err = "certfile";

// 걸린 것이 있으면 받아 둔 임시 파일을 지우고 돌려보낸다
if (err != null) {
	Enumeration names = multi.getFileNames();
	while (names.hasMoreElements()) {
		File tmp = multi.getFile((String) names.nextElement());
		if (tmp != null) tmp.delete();
	}
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp?err=" + err + (edit ? "&mode=edit" : ""));
	return;
}

// 6. CaregiverBean 조립
CaregiverBean cBean = new CaregiverBean();
cBean.setMemberId(memberId);
cBean.setGender(edit ? old.getGender() : gender);
cBean.setAgeRange(edit ? old.getAgeRange() : ageRange);
cBean.setCareerYear(careerYear);
cBean.setCareerText(careerText);
cBean.setIntro(intro);
cBean.setDayBit(dayBit);
cBean.setStartTime(startTime);
cBean.setEndTime(endTime);
cBean.setPay(pay);
cBean.setPayNego(payNego);

// 7. CaregiverOptionBean 목록 조립 — 대상·업무·자격의 "그 밖" 은 code_value 와 함께 etc_text 에 직접 입력값을 담는다
Vector<CaregiverOptionBean> optList = new Vector<CaregiverOptionBean>();

for (int i = 0; i < targets.length; i++) {
	CaregiverOptionBean opt = new CaregiverOptionBean();
	opt.setMemberId(memberId);
	opt.setKind("TARGET");
	opt.setCodeValue(targets[i]);
	if ("ETC".equals(targets[i])) opt.setEtcText(targetEtc);
	optList.addElement(opt);
}
for (int i = 0; i < tasks.length; i++) {
	CaregiverOptionBean opt = new CaregiverOptionBean();
	opt.setMemberId(memberId);
	opt.setKind("TASK");
	opt.setCodeValue(tasks[i]);
	if ("기타".equals(tasks[i])) opt.setEtcText(taskEtc);
	optList.addElement(opt);
}
for (int i = 0; i < regions.length; i++) {
	CaregiverOptionBean opt = new CaregiverOptionBean();
	opt.setMemberId(memberId);
	opt.setKind("REGION");
	opt.setCodeValue(regions[i]);
	optList.addElement(opt);
}
if (certs != null) {
	for (int i = 0; i < certs.length; i++) {
		CaregiverOptionBean opt = new CaregiverOptionBean();
		opt.setMemberId(memberId);
		opt.setKind("CERT");
		opt.setCodeValue(certs[i]);
		if ("ETC".equals(certs[i])) opt.setEtcText(certEtc);
		optList.addElement(opt);
	}
}
// 직접 입력한 경험 상황 태그 — 매칭이 끝날 때마다 쌓이는 횟수는 0 에서 시작한다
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

// 8. 파일을 임시 폴더에서 제자리로 옮기고 UploadFileBean 조립
//    저장 이름은 "아이디_종류_시간_원래이름" (중복 방지). 파일의 주인은 upload_file.member_id 에 적힌다
Vector<UploadFileBean> fileList = new Vector<UploadFileBean>();

if (photoSaved != null) {
	File src = new File(tempDir, photoSaved);
	/* 저장 이름에는 올린 파일의 원래 이름을 붙이지 않는다 — 이름에 ".." 나 공백·특수문자가 있으면 파일을 열 수 없다.
	   확장자는 위에서 허용 목록으로 검사한 값만 쓴다 */
	String newSavedName = memberId + "_profile_" + System.currentTimeMillis() + "." + photoSaved.substring(photoSaved.lastIndexOf('.') + 1).toLowerCase();
	File dest = new File(UploadPath.PROFILE, newSavedName);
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
if (certSaved != null) {
	File src = new File(tempDir, certSaved);
	String newSavedName = memberId + "_cert_" + System.currentTimeMillis() + "." + certSaved.substring(certSaved.lastIndexOf('.') + 1).toLowerCase();
	File dest = new File(UploadPath.CERT, newSavedName);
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

// 9. DB 저장 — 반려 후 재신청이면 고치고, 처음이면 새로 넣는다
if (edit) {
	/* 보유 자격은 관리자가 자격증 사본으로 확인한 값이다. 고치기에서 자격을 새로 더하거나 바꾸거나 사본을 새로 올리면
	   승인을 다시 받아야 한다. 자격을 빼는 것만이면 확인할 것이 없으므로 바로 반영한다.
	   (고치기 전의 자격은 updateCaregiver 가 옵션을 지우기 전에 읽어 둔다) */
	boolean certChanged = certSaved != null;
	Vector<CaregiverOptionBean> oldCerts = cMgr.listOption(memberId, "CERT");
	if (certs != null) {
		for (int i = 0; i < certs.length && !certChanged; i++) {
			boolean had = false;
			for (CaregiverOptionBean oc : oldCerts) {
				if (certs[i].equals(oc.getCodeValue())) {
					had = true;
					// "그 밖" 은 직접 적은 말이 달라졌어도 바뀐 것이다
					if ("ETC".equals(certs[i]) && !certEtc.trim().equals(oc.getEtcText() == null ? "" : oc.getEtcText().trim())) had = false;
					break;
				}
			}
			if (!had) certChanged = true;
		}
	}

	cMgr.updateCaregiver(cBean, optList);
	cMgr.insertUploadFiles(memberId, fileList);
	boolean wasApproved = "APPROVED".equals(old.getApproveStatus());
	if (certChanged && wasApproved) cMgr.requestReapproval(memberId);      // 승인 대기로 되돌린다 — 검색·추천·제안에서 빠지고 관리자가 다시 확인한다
	// 프로필이 바뀌었으니 이 돌보미가 들어 있던 추천을 다시 계산한다
	RecommendMgr rec = new RecommendMgr();
	Vector<Integer> recNos = cMgr.listRecalcRequestNo(memberId);
	for (int i = 0; i < recNos.size(); i++) rec.makeRecommend(recNos.get(i).intValue());
	response.sendRedirect(request.getContextPath() + "/care/caregiverMypage.jsp" + ((certChanged && wasApproved) ? "?msg=certpending" : ""));
	return;
} else if (reapply) {
	cMgr.reapplyCaregiver(cBean, optList, fileList);
} else {
	cMgr.insertCaregiver(cBean, optList, fileList);
}

// 10. 저장이 정말 됐는지 확인한다 (Mgr 는 실패해도 예외를 밖으로 던지지 않는다)
CaregiverBean saved = cMgr.getCaregiver(memberId);
if (saved == null || !"PENDING".equals(saved.getApproveStatus())) {
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp?err=save");
	return;
}

// 11. 승인 대기 안내 — 메인 화면 위쪽에 안내 띠가 나온다 (MEM-04)
response.sendRedirect(request.getContextPath() + "/index.jsp?approve=PENDING");
%>
