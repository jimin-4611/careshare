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
	 *   3 = 탈퇴한 회원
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
				else if ("WITHDRAWN".equals(status))   result = 3;   // 탈퇴
				else                                   result = 2;   // 성공
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 회원 한 줄을 넣는다. 비밀번호는 SQL 안에서 해시한다.
	 *  장기요양등급 보유 여부는 보호자가 가입 화면에서 동의하고 고른 경우에만 Y (10월 7일 추가, B-12) */
	public void insertMember(MemberBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into member"
			    + " (member_id, passwd, member_type, name, phone, email,"
			    + "  zipcode, addr1, addr2, gu, care_grade_yn)"
			    + " values (?, sha2(?, 256), ?, ?, ?, ?, ?, ?, ?, ?, ?)";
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
			pstmt.setString(11, "Y".equals(bean.getCareGradeYn()) ? "Y" : "N");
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
			    + "       zipcode = ?, addr1 = ?, addr2 = ?, gu = ?, care_grade_yn = ?"
			    + " where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getName());
			pstmt.setString(2, bean.getPhone());
			pstmt.setString(3, bean.getEmail());
			pstmt.setString(4, bean.getZipcode());
			pstmt.setString(5, bean.getAddr1());
			pstmt.setString(6, bean.getAddr2());
			pstmt.setString(7, bean.getGu());
			pstmt.setString(8, bean.getCareGradeYn());   // MEM-05 등급 보유 여부
			pstmt.setString(9, bean.getMemberId());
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
	 * 탈퇴를 막는 일들을 한 줄씩 돌려준다. 비어 있으면 탈퇴할 수 있다 (MEM-07).
	 * 탈퇴 화면(leave.jsp)은 이 목록을 그대로 보여 주고, leaveProc 는 비어 있는지만 본다.
	 * 두 곳이 같은 메서드를 쓰므로 보여 주는 것과 막는 것이 어긋나지 않는다.
	 *
	 * 막는 것 (10월 6일 수정 — 전에는 보호자 매칭 확정과 대여 중·연체만 봤다)
	 *   1) 보호자로서 매칭이 확정된 요청서
	 *   2) 돌보미로서 맡은, 매칭이 확정된 돌봄. 돌봄 날에 돌보미가 사라지면 안 된다
	 *   3) 대여 — 접수(REQUESTED) · 승인(APPROVED) · 대여 중(RENTED) · 연체(OVERDUE).
	 *      접수·승인 건은 기관이 처리 중이거나 물건을 준비해 둔 상태라 함께 막는다 (형락 결정)
	 * 모집 중인 요청서는 막지 않는다. leaveProc 가 탈퇴할 때 자동으로 취소한다 (형락 결정).
	 */
	public Vector<String> listWithdrawBlock(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> vlist = new Vector<String>();

		try {
			con = pool.getConnection();

			/* 1) 보호자로서 매칭이 확정된 요청서 */
			sql = "select request_no from care_request"
			    + " where member_id = ? and status = 'MATCHED'"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement("돌봄 요청서 #" + rs.getInt(1) + " · 매칭 확정 (돌봄을 마치신 뒤 탈퇴하실 수 있습니다)");
			}
			rs.close();
			pstmt.close();

			/* 2) 돌보미로서 맡은 돌봄 */
			sql = "select request_no from care_request"
			    + " where caregiver_id = ? and status = 'MATCHED'"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement("맡으신 돌봄 #" + rs.getInt(1) + " · 매칭 확정 (돌봄을 마치신 뒤 탈퇴하실 수 있습니다)");
			}
			rs.close();
			pstmt.close();

			/* 3) 진행 중인 대여 — 품목명과 기관 이름을 같이 보여 준다 */
			sql = "select r.rental_no, p.item_name, a.agency_name, r.status"
			    + "  from rental r"
			    + "  join product p on r.product_no = p.product_no"
			    + "  join agency  a on p.agency_no  = a.agency_no"
			    + " where r.member_id = ?"
			    + "   and r.status in ('REQUESTED', 'APPROVED', 'RENTED', 'OVERDUE')"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				String st = rs.getString(4);
				String stName = null;
				String how = null;
				if ("REQUESTED".equals(st))     { stName = "승인 대기"; how = "마이페이지 대여 내역에서 신청을 취소하시면 됩니다"; }
				else if ("APPROVED".equals(st)) { stName = "수령 대기"; how = "기관이 승인한 건이라 기관에 연락해 정리해 주세요"; }
				else if ("RENTED".equals(st))   { stName = "대여 중";   how = "기관에 반납하신 뒤 탈퇴하실 수 있습니다"; }
				else                            { stName = "연체";      how = "기관에 반납하신 뒤 탈퇴하실 수 있습니다"; }
				vlist.addElement("대여 #" + rs.getInt(1) + " · " + rs.getString(2) + " (" + rs.getString(3) + ") · "
				               + stName + " (" + how + ")");
			}
			rs.close();
			pstmt.close();

			/* 4) 기관 회원 — 우리 기관 물품의 진행 중인 대여 (10월 8일 추가)
			      기관이 빠지면 빌려 간 이용자가 반납할 곳이 없어진다. 건수만 상태별로 알려 준다 */
			sql = "select r.status, count(*)"
			    + "  from rental r"
			    + "  join product p on r.product_no = p.product_no"
			    + "  join agency  a on p.agency_no  = a.agency_no"
			    + " where a.member_id = ?"
			    + "   and r.status in ('REQUESTED', 'APPROVED', 'RENTED', 'OVERDUE')"
			    + " group by r.status"
			    + " order by field(r.status, 'REQUESTED', 'APPROVED', 'RENTED', 'OVERDUE')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				String st = rs.getString(1);
				String stName = "REQUESTED".equals(st) ? "승인 대기" : "APPROVED".equals(st) ? "수령 대기"
				              : "RENTED".equals(st) ? "대여 중" : "연체";
				vlist.addElement("우리 기관 물품 대여 " + rs.getInt(2) + "건 · " + stName
				               + " (신청 관리에서 모두 정리하신 뒤 탈퇴하실 수 있습니다)");
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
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
	 * 회원 선택 항목을 읽는다 (MEM-06 · MYP-08).
	 *   kind = TARGET        돌봄 대상 (code_value 에 SENIOR / DISABLED / INFANT / ETC)
	 *   kind = INTEREST_TAG  관심 태그 (tag_code, alarm_yn) — 태그 이름도 같이 읽는다
	 */
	public Vector<MemberOptionBean> getOption(String memberId, String kind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<MemberOptionBean> vlist = new Vector<MemberOptionBean>();

		try {
			con = pool.getConnection();
			sql = "select o.option_no, o.kind, o.code_value, o.tag_code, o.etc_text, o.alarm_yn, t.tag_name"
			    + "  from member_option o left join tag t on o.tag_code = t.tag_code"
			    + " where o.member_id = ? and o.kind = ?"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, kind);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				MemberOptionBean bean = new MemberOptionBean();
				bean.setOptionNo(rs.getInt("option_no"));
				bean.setMemberId(memberId);
				bean.setKind(rs.getString("kind"));
				bean.setCodeValue(rs.getString("code_value"));
				bean.setTagCode(rs.getString("tag_code"));
				bean.setEtcText(rs.getString("etc_text"));
				bean.setAlarmYn(rs.getString("alarm_yn"));
				bean.setTagName(rs.getString("tag_name"));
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
	 * 돌봄 대상을 저장한다 (MEM-01 · MEM-06). 옛 값을 지우고 새로 넣는다.
	 * 기타(ETC)를 고르면 직접 적은 말을 etc_text 에 담는다. 점수 계산에는 쓰지 않는다.
	 * 정해 둔 네 가지 코드가 아니면 넣지 않는다. 화면을 거치지 않고 이상한 값이 올 수 있다.
	 */
	public void saveTarget(String memberId, String[] targets, String etcText) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from member_option where member_id = ? and kind = 'TARGET'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
			pstmt.close();

			if (targets != null) {
				sql = "insert into member_option (member_id, kind, code_value, etc_text)"
				    + " values (?, 'TARGET', ?, ?)";
				pstmt = con.prepareStatement(sql);
				for (int i = 0; i < targets.length; i++) {
					String t = targets[i];
					if (!"SENIOR".equals(t) && !"DISABLED".equals(t)
					    && !"INFANT".equals(t) && !"ETC".equals(t)) continue;
					pstmt.setString(1, memberId);
					pstmt.setString(2, t);
					pstmt.setString(3, ("ETC".equals(t) && etcText != null && !"".equals(etcText.trim()))
					                   ? etcText.trim() : null);
					pstmt.executeUpdate();
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 관심 태그를 저장한다 (MYP-08). 옛 값을 지우고 새로 넣는다.
	 *   tagCodes   : 고른 태그 코드. 최대 3개까지만 넣는다
	 *   alarmCodes : 그중 알림을 받을 태그 코드
	 * 관심 태그는 상황 태그만 된다 (설계서 6.6 "관심 태그(상황 태그, 최대 3개)", 10월 7일 수정, C-23).
	 * 새로 고르는 태그는 관리자가 사용 중으로 둔 것만 들어간다 (tag.use_yn = 'Y').
	 * 이미 가지고 있던 태그는 관리자가 미사용으로 바꿨어도 그대로 지킨다 (ADM-06 "이미 부여된 기록은 유지").
	 * 전에는 미사용 태그가 프로필을 저장할 때마다 지워졌다.
	 */
	public void saveInterestTag(String memberId, String[] tagCodes, String[] alarmCodes) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			/* 지우기 전에 원래 가지고 있던 태그를 기억해 둔다 */
			java.util.HashSet<String> had = new java.util.HashSet<String>();
			sql = "select tag_code from member_option where member_id = ? and kind = 'INTEREST_TAG'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			ResultSet rs = pstmt.executeQuery();
			while (rs.next()) had.add(rs.getString("tag_code"));
			rs.close();
			pstmt.close();

			sql = "delete from member_option where member_id = ? and kind = 'INTEREST_TAG'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
			pstmt.close();

			if (tagCodes != null) {
				/* 상황 태그이고, 사용 중이거나 원래 가지고 있던 태그일 때만 한 줄이 들어간다 */
				sql = "insert into member_option (member_id, kind, tag_code, alarm_yn)"
				    + " select ?, 'INTEREST_TAG', tag_code, ? from tag"
				    + "  where tag_code = ? and tag_kind = 'SITUATION' and (use_yn = 'Y' or ? = 'Y')";
				pstmt = con.prepareStatement(sql);
				int cnt = 0;
				for (int i = 0; i < tagCodes.length && cnt < 3; i++) {
					boolean alarm = false;
					if (alarmCodes != null) {
						for (int k = 0; k < alarmCodes.length; k++) {
							if (tagCodes[i].equals(alarmCodes[k])) alarm = true;
						}
					}
					pstmt.setString(1, memberId);
					pstmt.setString(2, alarm ? "Y" : "N");
					pstmt.setString(3, tagCodes[i]);
					pstmt.setString(4, had.contains(tagCodes[i]) ? "Y" : "N");
					cnt += pstmt.executeUpdate();
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 돌보미·기관의 승인 상태를 읽는다 (MEM-04 로그인 안내).
	 * 돌려주는 배열 : [0] 승인 상태  [1] 반려 사유
	 *   승인 상태 — APPROVED / PENDING / REJECTED
	 *              NONE = 회원가입만 하고 돌보미·기관 등록을 아직 안 함
	 * 보호자·관리자는 승인이 없으므로 APPROVED 로 돌려준다.
	 */
	public String[] getApprove(String memberId, String memberType) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String[] result = { "APPROVED", null };

		try {
			if ("CAREGIVER".equals(memberType)) {
				sql = "select approve_status, reject_reason from caregiver where member_id = ?";
			} else if ("AGENCY".equals(memberType)) {
				sql = "select approve_status, reject_reason from agency where member_id = ?"
				    + " order by agency_no desc limit 1";
			} else {
				return result;                        // finally 는 그대로 돈다
			}
			con = pool.getConnection();
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				result[0] = rs.getString("approve_status");
				result[1] = rs.getString("reject_reason");
			} else {
				result[0] = "NONE";
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 활동 지역(구)만 바꾼다 (MEM-06). 부산 안의 구·군 이름이 들어온다. */
	public void updateGu(String memberId, String gu) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update member set gu = ? where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, gu);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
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
