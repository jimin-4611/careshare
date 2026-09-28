package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

/**
 * 회원 관리 — 케어 ① (팀장) 담당
 *
 * ★ 이 클래스가 팀 공통 견본이다. 다른 Mgr 는 전부 이 모양을 그대로 따라 만든다.
 *   AI 에게 시킬 때도 이 파일을 통째로 붙여 주고 "이 스타일로 만들어라" 하면 된다.
 *
 * 지키는 규칙 여섯 가지
 *   1) con / pstmt / rs / sql 을 메서드 맨 위에 모두 null 로 선언하고 try 안에서는 대입만 한다
 *   2) pstmt.setString() 인자에는 값을 직접 넣는다 (다시 쓰는 값만 변수로 받는다)
 *   3) insert / update / delete 의 반환 타입은 boolean 이 아니라 void 다
 *   4) 목록은 Vector<XxxBean> 으로 돌려준다
 *   5) finally 에서 pool.freeConnection(con, pstmt, rs) 를 반드시 부른다
 *   6) ORDER BY 는 컬럼 번호로 쓴다
 *
 * 비밀번호는 평문으로 넣지 않는다. SQL 안에서 sha2(?, 256) 으로 바꿔 넣고,
 * 비교할 때도 sha2(?, 256) 과 맞춰 본다. 자바에서 해시를 만들지 않는다.
 */
public class MemberMgr {

	private DBConnectionMgr pool;

	public MemberMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** 아이디가 이미 있으면 true (= 쓸 수 없다) */
	public boolean duplicationId(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			sql = "select member_id from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			flag = rs.next();          // 한 줄이라도 나오면 이미 있는 아이디다
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return flag;
	}

	/**
	 * 로그인 결과를 숫자로 돌려준다.
	 *   0 = 아이디가 없음
	 *   1 = 비밀번호가 다름
	 *   2 = 성공
	 *   3 = 정지되었거나 탈퇴한 회원
	 * 화면에서 어느 쪽이 틀렸는지 알려 주려면 이렇게 나눠야 한다.
	 */
	public int loginMember(String memberId, String passwd) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = 0;

		try {
			con = pool.getConnection();
			sql = "select passwd, status from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if (!rs.next()) {
				result = 0;                                    // 아이디 없음
			} else {
				String dbPasswd = rs.getString("passwd");
				String status   = rs.getString("status");
				rs.close();
				pstmt.close();

				/* 넘어온 비밀번호를 해시해서 저장된 것과 맞춰 본다 */
				sql = "select sha2(?, 256) = ? as ok";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, passwd);
				pstmt.setString(2, dbPasswd);
				rs = pstmt.executeQuery();
				rs.next();

				if (rs.getInt("ok") != 1)              result = 1;   // 비밀번호 다름
				else if (!"ACTIVE".equals(status))     result = 3;   // 정지·탈퇴
				else                                   result = 2;   // 성공
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 회원 한 줄을 넣는다. 비밀번호는 SQL 안에서 해시한다. */
	public void insertMember(MemberBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into member"
			    + " (member_id, passwd, member_type, name, phone, email,"
			    + "  zipcode, addr1, addr2, gu)"
			    + " values (?, sha2(?, 256), ?, ?, ?, ?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  bean.getMemberId());
			pstmt.setString(2,  bean.getPasswd());      // 평문을 넣으면 sha2 가 해시한다
			pstmt.setString(3,  bean.getMemberType());
			pstmt.setString(4,  bean.getName());
			pstmt.setString(5,  bean.getPhone());
			pstmt.setString(6,  bean.getEmail());
			pstmt.setString(7,  bean.getZipcode());
			pstmt.setString(8,  bean.getAddr1());
			pstmt.setString(9,  bean.getAddr2());
			pstmt.setString(10, bean.getGu());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 아이디로 회원 한 명을 읽는다. 없으면 null 을 돌려준다. */
	public MemberBean getMember(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		MemberBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select member_id, member_type, name, phone, email,"
			    + "       zipcode, addr1, addr2, gu,"
			    + "       care_grade_yn, rent_grade, match_grade, status, reg_date"
			    + "  from member"
			    + " where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new MemberBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setMemberType(rs.getString("member_type"));
				bean.setName(rs.getString("name"));
				bean.setPhone(rs.getString("phone"));
				bean.setEmail(rs.getString("email"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setCareGradeYn(rs.getString("care_grade_yn"));
				bean.setRentGrade(rs.getString("rent_grade"));
				bean.setMatchGrade(rs.getString("match_grade"));
				bean.setStatus(rs.getString("status"));
				bean.setRegDate(rs.getString("reg_date"));   // 날짜는 String 으로 받는다
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 회원 정보를 고친다. 비밀번호와 아이디는 여기서 건드리지 않는다. */
	public void updateMember(MemberBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update member"
			    + "   set name = ?, phone = ?, email = ?,"
			    + "       zipcode = ?, addr1 = ?, addr2 = ?, gu = ?"
			    + " where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getName());
			pstmt.setString(2, bean.getPhone());
			pstmt.setString(3, bean.getEmail());
			pstmt.setString(4, bean.getZipcode());
			pstmt.setString(5, bean.getAddr1());
			pstmt.setString(6, bean.getAddr2());
			pstmt.setString(7, bean.getGu());
			pstmt.setString(8, bean.getMemberId());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 비밀번호만 따로 바꾼다 */
	public void updatePasswd(String memberId, String newPasswd) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update member set passwd = sha2(?, 256) where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, newPasswd);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 탈퇴 — 줄을 지우지 않고 상태만 바꾼다.
	 * 지워 버리면 이 회원이 쓴 글과 후기가 외래키 때문에 같이 날아간다.
	 */
	public void withdrawMember(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update member set status = 'WITHDRAWN' where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 탈퇴할 수 있는지 본다. 돌려주는 값은 막는 이유다.
	 *   0 = 탈퇴할 수 있음
	 *   1 = 진행 중인 매칭이 있음
	 *   2 = 반납하지 않은 물품이 있음
	 * 돌봄이 진행 중인데 회원이 사라지면 상대편이 연락할 길이 없어진다.
	 * 물품도 빌린 채로 탈퇴하면 기관이 찾을 수 없다.
	 */
	public int checkWithdraw(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int reason = 0;

		try {
			con = pool.getConnection();

			/* 1) 진행 중인 매칭 — 확정됐고 아직 끝나지 않은 요청서 */
			sql = "select count(*) from care_request"
			    + " where member_id = ? and status = 'MATCHED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			rs.next();
			if (rs.getInt(1) > 0) reason = 1;
			rs.close();
			pstmt.close();

			/* 2) 반납하지 않은 물품 — 빌려 간 것과 연체된 것 */
			if (reason == 0) {
				sql = "select count(*) from rental"
				    + " where member_id = ? and status in ('RENTED', 'OVERDUE')";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
				rs = pstmt.executeQuery();
				rs.next();
				if (rs.getInt(1) > 0) reason = 2;
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return reason;
	}

	/**
	 * 우편번호 찾기 — 동 이름(area3)으로 LIKE 검색한다. 수업 ch14 와 같은 방식이다.
	 * 부산 안의 주소만 돌려준다.
	 */
	public Vector<ZipcodeBean> searchZipcode(String area3) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ZipcodeBean> vlist = new Vector<ZipcodeBean>();

		try {
			con = pool.getConnection();
			sql = "select zipcode, area1, area2, area3"
			    + "  from zipcode"
			    + " where area3 like ?"
			    + "   and area1 = '부산광역시'"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + area3 + "%");
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ZipcodeBean bean = new ZipcodeBean();
				bean.setZipcode(rs.getString("zipcode"));
				bean.setArea1(rs.getString("area1"));
				bean.setArea2(rs.getString("area2"));
				bean.setArea3(rs.getString("area3"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 회원 가입할 때 고른 알림 설정 같은 여러 줄짜리 값을 넣는다.
	 * member_option 은 kind 로 종류를 나눠 한 테이블에 모아 둔다.
	 */
	public void insertOption(String memberId, String kind, String[] values) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (values == null) return;

		try {
			con = pool.getConnection();
			sql = "insert into member_option (member_id, kind, code_value) values (?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < values.length; i++) {
				pstmt.setString(1, memberId);
				pstmt.setString(2, kind);
				pstmt.setString(3, values[i]);
				pstmt.executeUpdate();
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
}
