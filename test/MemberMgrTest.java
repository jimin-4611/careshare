import careshare.common.*;
import java.util.Vector;

/** MemberMgr 이 실제 DB 에 대고 제대로 도는지 확인한다 */
public class MemberMgrTest {
	static int ok = 0, ng = 0;
	static void check(String what, boolean pass, String detail) {
		System.out.printf("  %s %-38s %s%n", pass ? "통과" : "실패", what, detail);
		if (pass) ok++; else ng++;
	}

	public static void main(String[] args) throws Exception {
		MemberMgr mgr = new MemberMgr();

		System.out.println("\n[1] 아이디 중복 확인");
		check("없는 아이디는 false", !mgr.duplicationId("aaa"), "duplicationId(aaa)");

		System.out.println("\n[2] 회원 가입");
		MemberBean b = new MemberBean();
		b.setMemberId("aaa");      b.setPasswd("1234");
		b.setMemberType("USER");   b.setName("이철수");
		b.setPhone("010-1234-5678"); b.setEmail("lee@mail.com");
		b.setZipcode("48094");     b.setAddr1("부산광역시 해운대구 좌동순환로 123");
		b.setAddr2("4동 502호");    b.setGu("해운대구");
		mgr.insertMember(b);
		check("가입 뒤 중복 확인은 true", mgr.duplicationId("aaa"), "duplicationId(aaa)");

		System.out.println("\n[3] 로그인");
		check("맞는 비밀번호 → 2",  mgr.loginMember("aaa", "1234") == 2, "= " + mgr.loginMember("aaa","1234"));
		check("틀린 비밀번호 → 1",  mgr.loginMember("aaa", "9999") == 1, "= " + mgr.loginMember("aaa","9999"));
		check("없는 아이디 → 0",    mgr.loginMember("zzz", "1234") == 0, "= " + mgr.loginMember("zzz","1234"));

		System.out.println("\n[4] 회원 조회 — 한글과 기본값");
		MemberBean g = mgr.getMember("aaa");
		check("조회됨",             g != null, g == null ? "null" : "ok");
		check("한글이 안 깨짐",      "이철수".equals(g.getName()), g.getName());
		check("주소 한글",          g.getAddr1().contains("해운대구"), g.getAddr1());
		check("기본값 status",      "ACTIVE".equals(g.getStatus()), g.getStatus());
		check("기본값 rent_grade",  "NORMAL".equals(g.getRentGrade()), g.getRentGrade());
		check("reg_date 가 채워짐", g.getRegDate() != null, String.valueOf(g.getRegDate()));

		System.out.println("\n[5] 비밀번호가 평문으로 저장되지 않았는지");
		check("SHA-256 64자로 저장", checkHash("aaa"), "passwd 길이 확인");

		System.out.println("\n[6] 정보 수정");
		g.setName("이영수"); g.setPhone("010-0000-1111");
		mgr.updateMember(g);
		check("이름이 바뀜", "이영수".equals(mgr.getMember("aaa").getName()), mgr.getMember("aaa").getName());

		System.out.println("\n[7] 비밀번호 변경");
		mgr.updatePasswd("aaa", "5678");
		check("옛 비밀번호는 실패", mgr.loginMember("aaa", "1234") == 1, "");
		check("새 비밀번호는 성공", mgr.loginMember("aaa", "5678") == 2, "");

		System.out.println("\n[8] 탈퇴 — 줄이 지워지지 않고 상태만 바뀌는지");
		mgr.withdrawMember("aaa");
		check("로그인 막힘 → 3",    mgr.loginMember("aaa", "5678") == 3, "");
		check("줄은 그대로 남음",    mgr.getMember("aaa") != null, "");

		System.out.println("\n[9] 우편번호 검색");
		Vector<ZipcodeBean> z = mgr.searchZipcode("좌동");
		check("검색이 오류 없이 돎", z != null, "결과 " + z.size() + "건 (데이터 없으면 0건이 정상)");

		System.out.println("\n[10] 여러 줄짜리 옵션");
		mgr.insertOption("aaa", "ALARM", new String[]{"MATCH", "RENTAL", "BOARD"});
		check("옵션 3줄 저장", countOption("aaa") == 3, countOption("aaa") + "줄");

		System.out.println("\n[11] 커넥션 반납 — 200번 불러도 풀이 넘치지 않는지");
		boolean leak = false;
		try {
			for (int i = 0; i < 200; i++) mgr.getMember("aaa");
		} catch (Exception e2) { leak = true; }
		check("200회 호출 후에도 정상", !leak && mgr.getMember("aaa") != null,
		      "freeConnection 이 빠졌으면 50회에서 멈춘다");

		System.out.printf("%n════ 통과 %d · 실패 %d ════%n", ok, ng);
		if (ng > 0) System.exit(1);
	}

	static boolean checkHash(String id) throws Exception {
		java.sql.Connection con = DBConnectionMgr.getInstance().getConnection();
		java.sql.PreparedStatement ps = con.prepareStatement("select passwd from member where member_id=?");
		ps.setString(1, id);
		java.sql.ResultSet rs = ps.executeQuery();
		rs.next();
		String p = rs.getString(1);
		boolean r = p.length() == 64 && !p.equals("1234") && !p.equals("5678");
		DBConnectionMgr.getInstance().freeConnection(con, ps, rs);
		return r;
	}
	static int countOption(String id) throws Exception {
		java.sql.Connection con = DBConnectionMgr.getInstance().getConnection();
		java.sql.PreparedStatement ps = con.prepareStatement(
			"select count(*) from member_option where member_id=? and kind='ALARM'");
		ps.setString(1, id);
		java.sql.ResultSet rs = ps.executeQuery();
		rs.next();
		int n = rs.getInt(1);
		DBConnectionMgr.getInstance().freeConnection(con, ps, rs);
		return n;
	}
}
