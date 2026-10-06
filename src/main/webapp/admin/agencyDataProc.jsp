<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.io.*" %>
<%@ page import="java.util.*" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%!
	private static class CsvRow {
		private Vector<String> values;
		private int lineNo;

		CsvRow(Vector<String> values, int lineNo) {
			this.values = values;
			this.lineNo = lineNo;
		}
	}

	private Vector<CsvRow> parseCsv(File file) throws IOException {
		PushbackReader reader = null;
		Vector<CsvRow> rows = new Vector<CsvRow>();
		Vector<String> values = new Vector<String>();
		StringBuffer value = new StringBuffer();
		boolean inQuotes = false;
		int lineNo = 1;
		int rowStartLine = 1;
		int ch = 0;

		try {
			reader = new PushbackReader(new InputStreamReader(new FileInputStream(file), "UTF-8"));
			while((ch = reader.read()) != -1) {
				if(inQuotes) {
					if(ch == '"') {
						int next = reader.read();
						if(next == '"') {
							value.append('"');
						} else {
							inQuotes = false;
							if(next != -1) reader.unread(next);
						}
					} else if(ch == '\r') {
						int next = reader.read();
						if(next != '\n' && next != -1) reader.unread(next);
						value.append('\n');
						lineNo++;
					} else if(ch == '\n') {
						value.append('\n');
						lineNo++;
					} else {
						value.append((char)ch);
					}
				} else if(ch == '"') {
					inQuotes = true;
				} else if(ch == ',') {
					values.addElement(value.toString());
					value.setLength(0);
				} else if(ch == '\r' || ch == '\n') {
					if(ch == '\r') {
						int next = reader.read();
						if(next != '\n' && next != -1) reader.unread(next);
					}
					values.addElement(value.toString());
					rows.addElement(new CsvRow(values, rowStartLine));
					values = new Vector<String>();
					value.setLength(0);
					lineNo++;
					rowStartLine = lineNo;
				} else {
					value.append((char)ch);
				}
			}

			if(inQuotes) {
				throw new IOException("CSV 큰따옴표가 닫히지 않았습니다.");
			}
			if(value.length() > 0 || values.size() > 0) {
				values.addElement(value.toString());
				rows.addElement(new CsvRow(values, rowStartLine));
			}
		} finally {
			if(reader != null) reader.close();
		}
		return rows;
	}

	private String trimToNull(String value) {
		if(value == null) return null;
		value = value.trim();
		return "".equals(value) ? null : value;
	}

	private String importKey(AgencyBean bean) {
		if(bean.getAgencyCode() != null) return "CODE:" + bean.getAgencyCode();
		if(bean.getBizNo() != null) return "BIZ:" + bean.getBizNo();
		return "NAMEGU:" + bean.getAgencyName() + "|" + bean.getGu();
	}

	private boolean isCsvFileName(String fileName) {
		return fileName != null && fileName.toLowerCase().endsWith(".csv");
	}
%>
<%
/* ADM-03 기관 데이터 CSV 업로드 처리 */
if (session.getAttribute("idKey") == null
		|| !"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

session.removeAttribute("adm03_newCount");
session.removeAttribute("adm03_updateCount");
session.removeAttribute("adm03_skipCount");
session.removeAttribute("adm03_missingCount");
session.removeAttribute("adm03_skipRows");
session.removeAttribute("adm03_fileError");

String resultUrl = request.getContextPath() + "/admin/index.jsp?tab=agencyData";
String savePath = application.getRealPath("/upload");
if(savePath == null) {
	session.setAttribute("adm03_fileError", "업로드 경로를 확인할 수 없습니다.");
	response.sendRedirect(resultUrl);
	return;
}

File uploadDir = new File(savePath);
if(!uploadDir.exists() && !uploadDir.mkdirs()) {
	session.setAttribute("adm03_fileError", "업로드 폴더를 준비하지 못했습니다.");
	response.sendRedirect(resultUrl);
	return;
}

MultipartRequest multi = null;
try {
	multi = new MultipartRequest(request, savePath, 6 * 1024 * 1024, "UTF-8",
			new DefaultFileRenamePolicy());
} catch (Exception e) {
	session.setAttribute("adm03_fileError", "CSV 파일을 업로드하지 못했습니다.");
	response.sendRedirect(resultUrl);
	return;
}

File csvFile = multi.getFile("agencyCsv");
String originalFileName = multi.getOriginalFileName("agencyCsv");
if(csvFile == null || originalFileName == null || !csvFile.exists() || csvFile.length() == 0) {
	session.setAttribute("adm03_fileError", "업로드할 CSV 파일을 선택해 주세요.");
	response.sendRedirect(resultUrl);
	return;
}
if(!isCsvFileName(originalFileName)) {
	if(csvFile.exists()) csvFile.delete();
	session.setAttribute("adm03_fileError", "CSV 파일만 업로드할 수 있습니다.");
	response.sendRedirect(resultUrl);
	return;
}

try {
	Vector<CsvRow> rows = parseCsv(csvFile);
	String[] headers = {"기관명", "기관유형", "공단기관코드", "사업자등록번호", "우편번호",
			"주소", "상세주소", "구", "연락처"};
	boolean validHeader = rows.size() > 0 && rows.get(0).values.size() == headers.length;
	if(validHeader) {
		String firstHeader = rows.get(0).values.get(0);
		if(firstHeader != null && firstHeader.startsWith("\ufeff")) {
			rows.get(0).values.set(0, firstHeader.substring(1));
		}
		for(int i = 0; i < headers.length; i++) {
			if(!headers[i].equals(rows.get(0).values.get(i))) {
				validHeader = false;
				break;
			}
		}
	}
	if(!validHeader) {
		session.setAttribute("adm03_fileError", "CSV 제목 줄이 지정된 9개 열과 일치하지 않습니다.");
		response.sendRedirect(resultUrl);
		return;
	}

	AgencyMgr mgr = new AgencyMgr();
	Vector<Integer> beforeAgencyNos = mgr.listAgencyNoForImport();
	Set<Integer> matchedAgencyNos = new HashSet<Integer>();
	Set<String> importKeys = new HashSet<String>();
	Vector<String> skipRows = new Vector<String>();
	int newCount = 0;
	int updateCount = 0;
	int skipCount = 0;

	for(int i = 1; i < rows.size(); i++) {
		CsvRow row = rows.get(i);
		String reason = null;
		AgencyBean bean = new AgencyBean();

		if(row.values.size() != headers.length) {
			reason = "열 개수 오류";
		} else {
			bean.setAgencyName(trimToNull(row.values.get(0)));
			bean.setAgencyType(trimToNull(row.values.get(1)));
			bean.setAgencyCode(trimToNull(row.values.get(2)));
			bean.setBizNo(trimToNull(row.values.get(3)));
			bean.setZipcode(trimToNull(row.values.get(4)));
			bean.setAddr1(trimToNull(row.values.get(5)));
			bean.setAddr2(trimToNull(row.values.get(6)));
			bean.setGu(trimToNull(row.values.get(7)));
			bean.setPhone(trimToNull(row.values.get(8)));

			if(bean.getAgencyName() == null) {
				reason = "기관명 없음";
			} else if(bean.getAgencyType() == null) {
				reason = "기관유형 없음";
			} else if(bean.getGu() == null) {
				reason = "구 없음";
			} else if(!"PUBLIC".equals(bean.getAgencyType())
					&& !"BRANCH".equals(bean.getAgencyType())
					&& !"RENTAL".equals(bean.getAgencyType())) {
				reason = "기관유형 코드 오류";
			} else if(!mgr.isBusanGu(bean.getGu())) {
				reason = "부산 16개 구·군 아님";
			} else if(!importKeys.add(importKey(bean))) {
				reason = "동일 기관 중복";
			}
		}

		if(reason == null) {
			try {
				Vector<AgencyBean> found = mgr.findAgencyForImport(bean);
				if(found.size() == 0) {
					mgr.insertAgencyData(bean);
					newCount++;
				} else if(found.size() == 1) {
					AgencyBean oldBean = found.get(0);
					if(oldBean.getMemberId() == null || "".equals(oldBean.getMemberId())) {
						mgr.updateUnjoinedAgencyData(oldBean.getAgencyNo(), bean);
					} else {
						mgr.fillJoinedAgencyBlank(oldBean.getAgencyNo(), bean);
					}
					matchedAgencyNos.add(Integer.valueOf(oldBean.getAgencyNo()));
					updateCount++;
				} else {
					reason = "기존 DB에서 같은 식별자로 복수 기관 조회";
				}
			} catch (Exception e) {
				e.printStackTrace();
				reason = "기관 데이터 처리 오류";
			}
		}

		if(reason != null) {
			skipCount++;
			skipRows.addElement(row.lineNo + "행 : " + reason);
		}
	}

	int missingCount = 0;
	for(int i = 0; i < beforeAgencyNos.size(); i++) {
		if(!matchedAgencyNos.contains(beforeAgencyNos.get(i))) {
			missingCount++;
		}
	}

	session.setAttribute("adm03_newCount", Integer.valueOf(newCount));
	session.setAttribute("adm03_updateCount", Integer.valueOf(updateCount));
	session.setAttribute("adm03_skipCount", Integer.valueOf(skipCount));
	session.setAttribute("adm03_missingCount", Integer.valueOf(missingCount));
	session.setAttribute("adm03_skipRows", skipRows);
	response.sendRedirect(resultUrl);
} catch (IOException e) {
	e.printStackTrace();
	session.setAttribute("adm03_fileError", "CSV 파일을 읽지 못했습니다.");
	response.sendRedirect(resultUrl);
} finally {
	if(csvFile != null && csvFile.exists()) csvFile.delete();
}
%>
