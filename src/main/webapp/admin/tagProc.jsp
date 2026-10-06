<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* 태그·단어 사전 등록·수정·사용 여부 처리 (ADM-06) */
// 관리자 권한 확인 (10월2일21시수정)
if (session.getAttribute("idKey") == null
	|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

// 태그 처리 요청값 확인 (10월2일21시수정)
String act = request.getParameter("act");
String tagCode = request.getParameter("tag_code");
if (tagCode != null) tagCode = tagCode.trim();
boolean validCode = tagCode != null && tagCode.length() > 0 && tagCode.length() <= 10;

TagMgr tagMgr = new TagMgr();

// 태그 사용 여부 변경 처리 (10월2일21시수정)
if (("enable".equals(act) || "disable".equals(act)) && validCode) {
	TagBean old = tagMgr.getTag(tagCode);
	if (old != null) tagMgr.updateTagUseYn(tagCode, "enable".equals(act) ? "Y" : "N");

// 태그 등록·수정 값 검증 및 저장 처리 (10월2일21시수정)
} else if (("insert".equals(act) || "update".equals(act)) && validCode) {
	String tagName = request.getParameter("tag_name");
	if (tagName != null) tagName = tagName.trim();
	String tagKind = request.getParameter("tag_kind");
	String targetType = request.getParameter("target_type");
	if (targetType != null) targetType = targetType.trim();
	String keywords = request.getParameter("keywords");
	if (keywords != null) keywords = keywords.trim();

	int sortNo = 0;
	boolean validSort = true;
	try { sortNo = Integer.parseInt(request.getParameter("sort_no")); } catch (Exception e2) { validSort = false; }

	boolean valid = tagName != null && tagName.length() > 0 && tagName.length() <= 30
		&& ("ITEM".equals(tagKind) || "SITUATION".equals(tagKind)) && validSort;
	if (targetType != null && !"".equals(targetType)
		&& !"SENIOR".equals(targetType) && !"DISABLED".equals(targetType) && !"INFANT".equals(targetType)) {
		valid = false;
	}
	if ("ITEM".equals(tagKind) && targetType != null && !"".equals(targetType)) valid = false;
	if (keywords != null && keywords.length() > 500) valid = false;
	if (keywords != null && !"".equals(keywords)) {
		String[] words = keywords.split(",", -1);
		for (int i = 0; i < words.length; i++) {
			if ("".equals(words[i].trim()) || !words[i].equals(words[i].trim())) valid = false;
		}
	}

	if (valid) {
		TagBean bean = new TagBean();
		bean.setTagCode(tagCode);
		bean.setTagName(tagName);
		bean.setTagKind(tagKind);
		bean.setTargetType(targetType == null || "".equals(targetType) ? null : targetType);
		bean.setKeywords(keywords == null || "".equals(keywords) ? null : keywords);
		bean.setUseYn("Y");
		bean.setSortNo(sortNo);

		if ("insert".equals(act) && tagMgr.getTag(tagCode) == null) {
			tagMgr.insertTag(bean);
		} else if ("update".equals(act) && tagMgr.getTag(tagCode) != null) {
			tagMgr.updateTag(bean);
		}
	}
}

// 처리 후 태그 관리 탭으로 이동 (10월2일21시수정)
response.sendRedirect(request.getContextPath() + "/admin/index.jsp?tab=tag");
%>
