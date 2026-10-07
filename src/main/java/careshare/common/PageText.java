package careshare.common;

import java.util.HashMap;

/**
 * 화면 하나의 안내 문구를 HTML 로 찍어 주는 도우미   담당 : 케어 ① (팀장)
 *
 * JSP 맨 위에서 한 번 만들고, 문구가 들어갈 자리에서 이름만 적는다.
 *
 *     PageText pageTxt = new PageText("care/home", "ADMIN".equals(loginType));
 *     <h2><%= pageTxt.text("care.home.need.title") %></h2>
 *     <%= pageTxt.list("care.home.need.steps") %>          ← 여러 줄 문구를 <ol><li> 로
 *     <%= pageTxt.text("care.home.job.open", openCount) %>  ← 문구 안의 {n} 자리에 숫자
 *     <%= pageTxt.text("search.nothing", "{q}", "<b>" + qHtml + "</b>") %>  ← {q} 자리에 검색어(HTML)
 *
 * 문구 안에서 [[ ]] 로 감싼 말은 <b> 로 찍어 강조한다. 예 "[[케어쉐어]]에서 찾아보세요"
 * 강조가 어떻게 보이는지는 화면이 정한다 (보통 굵게, 메인 큰 제목은 이미 굵어서 민트색).
 *
 * ── 일반 회원에게는 문구만 나간다 (HTML 특수문자는 바꿔서 찍는다).
 * ── 관리자에게는 문구를 st-edit 칸으로 감싸서 내보낸다. bottom.jsp 의 스크립트가
 *    그 옆에 연필을 붙이고, 누르면 그 자리에서 고쳐 저장한다 (admin/siteTextProc.jsp).
 * ── DB 에 그 문구가 없으면 일반 회원에게는 빈칸, 관리자에게는 "(문구 없음)" 이 보인다.
 *    관리자가 그 자리를 채우면 표에 새 줄이 생긴다.
 *
 * 문구는 관리자가 적은 글자 그대로 보여 준다. 태그를 넣어도 글자로 보인다.
 * 줄바꿈은 여러 줄 문구(multi_yn = Y)에서만 살린다.
 */
public class PageText {

	private String pageKey;
	private boolean admin;
	private HashMap<String, SiteTextBean> map;

	public PageText(String pageKey, boolean admin) {
		this.pageKey = pageKey;
		this.admin   = admin || preview();
		this.map     = new SiteTextMgr().getPage(pageKey);
	}

	/* 관리자 문구 수정 탭이 돌보미 · 기관 화면을 그 회원 화면으로 띄우는 중인지 (10월 7일 추가).
	   그때는 화면이 보는 로그인 정보가 그 회원이라 admin 값이 false 로 들어오므로 여기서 켠다.
	   켜고 끄는 일은 SiteTextPreviewFilter 가 요청 하나가 도는 동안만 한다 */
	private static final ThreadLocal<Boolean> PREVIEW = new ThreadLocal<Boolean>();

	public static void setPreview(boolean on) {
		if (on) PREVIEW.set(Boolean.TRUE);
		else PREVIEW.remove();
	}

	public static boolean preview() {
		return Boolean.TRUE.equals(PREVIEW.get());
	}

	/** 한 줄 문구 (여러 줄 문구면 줄마다 <br>) */
	public String text(String key) {
		return text(key, -1);
	}

	/** 문구 안의 {n} 자리에 숫자를 굵게 넣는다. 예 "요청서가 {n}건 열려 있습니다" */
	public String text(String key, int n) {
		if (n < 0) return text(key, null, null);
		return text(key, "{n}", "<b>" + n + "</b>");
	}

	/** 문구 안의 tok 자리(예 {q})에 valHtml 을 넣는다. valHtml 은 부르는 쪽이 이미 HTML 특수문자를 바꾼 값이어야 한다 */
	public String text(String key, String tok, String valHtml) {
		SiteTextBean b = map.get(key);
		if (b == null) return missing(key, "st-text");
		String html = bold(h(b.getContent()));
		if ("Y".equals(b.getMultiYn())) html = html.replace("\n", "<br>");
		if (tok != null) html = html.replace(tok, valHtml);
		if (!admin) return html;
		/* 감싸는 칸을 span 이 아니라 st-text 로 만든다 (10월 6일 수정).
		   화면마다 ".hero h1 span" 처럼 span 에 모양을 거는 규칙이 있어서, span 으로 감싸면
		   관리자 화면에서만 문구 전체에 그 모양(색)이 묻었다. st-text 는 어떤 규칙에도 걸리지 않는 이름이다 */
		return "<st-text" + attr(b, tok, valHtml) + ">" + html + "</st-text>";
	}

	/** 여러 줄 문구를 줄마다 <li> 로 바꿔 <ol> 째로 돌려준다 (단계 안내) */
	public String list(String key) {
		SiteTextBean b = map.get(key);
		if (b == null) return admin ? "<ol>" + missing(key, "li") + "</ol>" : "<ol></ol>";
		StringBuffer sb = new StringBuffer();
		String[] lines = b.getContent().split("\n");
		for (int i = 0; i < lines.length; i++) {
			if (lines[i].trim().length() == 0) continue;
			sb.append("<li>").append(bold(h(lines[i].trim()))).append("</li>");
		}
		return "<ol" + (admin ? attr(b, null, null) : "") + ">" + sb.toString() + "</ol>";
	}

	/* 관리자 화면에서 연필 스크립트가 읽는 값들. 원래 문구(data-raw)를 따로 넣어 두는 것은
	   화면에는 {n} 이 숫자로 바뀌어 찍히기 때문이다. 고칠 때는 {n} 이 그대로 보여야 한다. */
	private String attr(SiteTextBean b, String tok, String valHtml) {
		return " class=\"st-edit\" data-key=\"" + h(b.getTextKey()) + "\" data-page=\"" + h(pageKey) + "\""
		     + " data-multi=\"" + ("Y".equals(b.getMultiYn()) ? "Y" : "N") + "\""
		     + " data-label=\"" + h(b.getLabel()) + "\""
		     + " data-raw=\"" + h(b.getContent()) + "\""
		     + (tok != null ? " data-tok=\"" + h(tok) + "\" data-val=\"" + h(valHtml) + "\"" : "");
	}

	/* [[말]] → <b>말</b>. 짝이 맞는 것만 바꾼다 (짝이 안 맞으면 글자 그대로 보인다) */
	private static String bold(String html) {
		return html.replaceAll("\\[\\[(.+?)\\]\\]", "<b>$1</b>");
	}

	/* DB 에 줄이 없는 문구 */
	private String missing(String key, String tag) {
		if (!admin) return "";
		return "<" + tag + " class=\"st-edit st-none\" data-key=\"" + h(key) + "\" data-page=\"" + h(pageKey) + "\""
		     + " data-multi=\"" + ("li".equals(tag) ? "Y" : "N") + "\" data-label=\"" + h(key) + "\" data-raw=\"\">"
		     + "(문구 없음)</" + tag + ">";
	}

	/* HTML 특수문자를 바꾼다 */
	private static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
		        .replace("\"", "&quot;").replace("'", "&#39;");
	}
}
