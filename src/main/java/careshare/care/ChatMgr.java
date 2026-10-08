package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 대화방 관리 — 케어 ② 담당
 * 
 * 대상 테이블: care_link, chat_message, care_request, member, caregiver
 * 기능 코드: MAT-06, MAT-16
 */
public class ChatMgr {

	private DBConnectionMgr pool;

	public ChatMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 연결 단건 조회 (care_link)
	 * 헤더 표시용 돌보미/보호자 이름 및 요청서 정보를 함께 조인하여 읽는다.
	 */
	public CareLinkBean getLink(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareLinkBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.started_by, l.status,"
			    + "       l.offer_start, l.offer_end, l.offer_pay, l.offer_msg, l.offer_date, l.reply_date, l.reg_date,"
			    + "       case when l.caregiver_id = ? then rm.name else cm.name end as partner_name,"
			    + "       r.target_type, r.gu, r.day_bit, r.start_time, r.end_time, r.status as req_status,"
			    + "       ifnull(r.rating, 0) as rating"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "  join member cm on l.caregiver_id = cm.member_id"
			    + "  join member rm on r.member_id = rm.member_id"
			    + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setInt(2, linkNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt(1));
				bean.setRequestNo(rs.getInt(2));
				bean.setCaregiverId(rs.getString(3));
				bean.setStartedBy(rs.getString(4));
				bean.setStatus(rs.getString(5));
				bean.setOfferStart(rs.getString(6));
				bean.setOfferEnd(rs.getString(7));
				bean.setOfferPay(rs.getInt(8));
				bean.setOfferMsg(rs.getString(9));
				bean.setOfferDate(rs.getString(10));
				bean.setReplyDate(rs.getString(11));
				bean.setRegDate(rs.getString(12));
				bean.setCaregiverName(rs.getString(13)); // 상대방 이름 저장 (아래에서 확정 전이면 가린다)
				bean.setTargetType(rs.getString(14));
				bean.setGu(rs.getString(15));
				bean.setDayBit(rs.getString(16));
				bean.setStartTime(rs.getString(17));
				bean.setEndTime(rs.getString(18));
				bean.setRequestStatus(rs.getString(19));
				bean.setRating(rs.getInt(20));
				// 설계서 3.9 : 매칭이 확정되기 전(그리고 취소된 뒤)에는 실명을 가린다
				if (!MatchMgr.isDisclosed(bean.getStatus(), bean.getRequestStatus())) {
					bean.setCaregiverName(MatchMgr.maskName(bean.getCaregiverName()));
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	// 기존 호출 코드 호환용
		public CareLinkBean getLink(int linkNo) {
			return getLink(linkNo, "");
		}

	/**
	 * 입장 권한 확인: 요청서 작성 보호자 또는 연결된 돌보미 본인인지 검증 (MAT-06)
	 */
	/**
	 * 보낼 글 자체의 검사 — 비었는지, 500자 안인지, 안내 메시지 글머리("[제안]" "[돌봄 요청]")를 흉내 내는지,
	 * 확정 전에 연락처를 적지 않았는지. 문제가 없으면 null, 있으면 이유 코드(empty / long / marker / contact).
	 * disclosed 는 상대의 실명·연락처가 공개된 대화인지(매칭 확정 뒤)이다.
	 */
	public static String checkText(String content, boolean disclosed) {
		if (content == null || content.trim().length() == 0) return "empty";
		if (textLength(content.trim()) > MAX_LEN)             return "long";
		if (MatchMgr.isMarker(content.trim()))               return "marker";
		if (!disclosed && MatchMgr.hasContact(content))      return "contact";
		return null;
	}

	/**
	 * 이 대화방에 이 사람이 이 글을 보낼 수 있는지 — 대화방에 낀 사람인지, 종료된 대화가 아닌지, 글 자체가 괜찮은지.
	 * 대화방 메시지를 저장하는 모든 길(chatSend · chatProc · chatStart)이 같은 검사를 하도록 한 곳에 둔다.
	 * 문제가 없으면 null, 있으면 이유 코드(perm / empty / long / marker / ended / contact).
	 */
	public String checkSend(int linkNo, String senderId, String content) {
		if (linkNo == 0 || senderId == null || !isMember(linkNo, senderId)) return "perm";
		String bad = checkText(content, true);                    // 연락처는 확정 여부를 본 뒤에 따로 본다
		if (bad != null && !"contact".equals(bad)) return bad;
		if (isRoomEnded(linkNo)) return "ended";
		CareLinkBean link = getLink(linkNo, senderId);
		if (link == null) return "perm";
		return checkText(content, MatchMgr.isDisclosed(link.getStatus(), link.getRequestStatus()));
	}

	/** 메시지 한 개의 글자 수 한도 (한글·영문·이모지 모두 한 글자로 센다). chat.jsp 의 글자 수 표시와 같은 값 */
	public static final int MAX_LEN = 500;

	/**
	 * 글자 수 — 줄바꿈(\r\n)은 한 글자로, 이모지처럼 두 칸을 쓰는 글자도 한 글자로 센다.
	 * 화면(chat.jsp)이 세는 방식과 같아야 화면에서 되던 글이 서버에서 막히지 않는다.
	 */
	public static int textLength(String s) {
		if (s == null) return 0;
		s = s.replace("\r\n", "\n");
		return s.codePointCount(0, s.length());
	}

	/* ── "입력 중" 표시 ───────────────────────────────────────────────
	   글을 치고 있다는 사실(글 내용은 아니다)만 서버 메모리에 짧게 둔다. 화면이 치는 동안 2초마다 알려 오고(chatTyping.jsp),
	   상대의 대화방이 1.5초마다 묻는 chatPoll.jsp 가 "4초 안에 알려 온 사람이 있는지" 를 돌려준다.
	   DB 에 쓰지 않으므로 서버가 다시 켜지면 사라지지만, 몇 초짜리 정보라 문제 없다. 키는 "연결번호:회원아이디". */
	private static final java.util.concurrent.ConcurrentHashMap<String, Long> TYPING = new java.util.concurrent.ConcurrentHashMap<String, Long>();
	private static final long TYPING_MS = 4000;

	/** 이 사람이 지금 이 대화방에서 글을 치고 있다고 기록한다 */
	public static void markTyping(int linkNo, String memberId) {
		long now = System.currentTimeMillis();
		TYPING.put(linkNo + ":" + memberId, now);
		if (TYPING.size() > 200) {                                // 오래된 기록을 치운다
			for (java.util.Map.Entry<String, Long> e : TYPING.entrySet()) if (now - e.getValue() > 60000) TYPING.remove(e.getKey());
		}
	}

	/** 입력을 멈췄거나 메시지를 보냈다 — 기록을 지운다 */
	public static void clearTyping(int linkNo, String memberId) {
		TYPING.remove(linkNo + ":" + memberId);
	}

	/** 이 대화방에서 나 말고 다른 사람이 지금(4초 안에) 글을 치고 있는지 */
	public static boolean isPartnerTyping(int linkNo, String myId) {
		long now = System.currentTimeMillis();
		String prefix = linkNo + ":";
		for (java.util.Map.Entry<String, Long> e : TYPING.entrySet()) {
			if (e.getKey().startsWith(prefix) && !e.getKey().equals(prefix + myId) && now - e.getValue() <= TYPING_MS) return true;
		}
		return false;
	}

	public boolean isMember(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			sql = "select count(*)"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + " where l.link_no = ? and (l.caregiver_id = ? or r.member_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();

			if (rs.next() && rs.getInt(1) > 0) {
				flag = true;
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return flag;
	}

	/**
	 * 대화 메시지 목록 조회 (시간순 정렬)
	 */
	public Vector<ChatMessageBean> listMessage(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ChatMessageBean> vlist = new Vector<ChatMessageBean>();

		try {
			con = pool.getConnection();
			sql = "select m.msg_no, m.link_no, m.sender_id, m.content, m.read_yn, m.reg_date,"
			    + "       ifnull(f.file_no, 0) as file_no, f.origin_name, ifnull(f.file_size, 0) as file_size"
			    + "  from chat_message m"
			    + "  left join upload_file f on f.use_kind = 'CHAT' and f.target_no = m.msg_no"
			    + " where m.link_no = ?"
			    + " order by m.reg_date, m.msg_no"; // 보낸 시각(reg_date) 오름차순, 같으면 번호 순 (컬럼 번호 정렬 규칙)
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ChatMessageBean bean = new ChatMessageBean();
				bean.setMsgNo(rs.getInt("msg_no"));
				bean.setLinkNo(rs.getInt("link_no"));
				bean.setSenderId(rs.getString("sender_id"));
				bean.setContent(rs.getString("content"));
				bean.setReadYn(rs.getString("read_yn"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setFileNo(rs.getInt("file_no"));
				bean.setFileName(rs.getString("origin_name"));
				bean.setFileSize(rs.getInt("file_size"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
	
	public Vector<ChatMessageBean> listNewMessage(int linkNo, int lastMsgNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ChatMessageBean> vlist = new Vector<ChatMessageBean>();

		try {
			con = pool.getConnection();
			sql = "select m.msg_no, m.link_no, m.sender_id, m.content, m.read_yn, m.reg_date,"
			    + "       ifnull(f.file_no, 0) as file_no, f.origin_name, ifnull(f.file_size, 0) as file_size"
			    + "  from chat_message m"
			    + "  left join upload_file f on f.use_kind = 'CHAT' and f.target_no = m.msg_no"
			    + " where m.link_no = ? and m.msg_no > ?"
			    + " order by m.msg_no asc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setInt(2, lastMsgNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ChatMessageBean bean = new ChatMessageBean();
				bean.setMsgNo(rs.getInt(1));
				bean.setLinkNo(rs.getInt(2));
				bean.setSenderId(rs.getString(3));
				bean.setContent(rs.getString(4));
				bean.setReadYn(rs.getString(5));
				bean.setRegDate(rs.getString(6));
				bean.setFileNo(rs.getInt(7));
				bean.setFileName(rs.getString(8));
				bean.setFileSize(rs.getInt(9));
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
	 * 상대방이 보낸 메시지 읽음 처리 (read_yn = 'Y') + 이 대화방을 가리키는 내 알림 읽음 처리
	 */
	public void readAll(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update chat_message"
			    + "   set read_yn = 'Y'"
			    + " where link_no = ? and sender_id != ? and read_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
			pstmt.close();

			// 이 대화방을 가리키는 내 알림도 읽은 것으로 본다 (새 메시지 · 제안 · 제안 수정 · 탈락 안내 등).
			// 대화방을 열었다는 건 그 알림이 알리려던 내용을 본 것이다. 대화방을 열 때와 열려 있는 방에 메시지가 올 때 모두 부른다
			String url = "/care/chat.jsp?link_no=" + linkNo;
			sql = "update alarm set read_yn = 'Y'"
			    + " where member_id = ? and read_yn = 'N' and (link_url = ? or link_url like ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, url);
			pstmt.setString(3, url + "&%");
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 로그인 회원의 진행 중인 대화방 목록 조회 (왼쪽 패널용)
	 */
	public Vector<CareLinkBean> listMyLink(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareLinkBean> vlist = new Vector<CareLinkBean>();

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.status, l.reg_date,"
			    + "       case when l.caregiver_id = ? then rm.name else cm.name end as partner_name,"
			    + "       (select count(*) from chat_message cm2 where cm2.link_no = l.link_no and cm2.sender_id != ? and cm2.read_yn = 'N') as unread_cnt"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "  join member cm on l.caregiver_id = cm.member_id"
			    + "  join member rm on r.member_id = rm.member_id"
			    + " where (l.caregiver_id = ? or r.member_id = ?)"
			    + "   and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')"
			    + " order by 5 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			pstmt.setString(4, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareLinkBean bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt(1));
				bean.setRequestNo(rs.getInt(2));
				bean.setCaregiverId(rs.getString(3));
				bean.setStatus(rs.getString(4));
				bean.setRegDate(rs.getString(5));
				bean.setCaregiverName(rs.getString(6));
				bean.setUnreadCount(rs.getInt(7));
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
	 * 메시지 저장 및 돌보미 응답률(response_rate) 갱신 (MAT-06)
	 */
	public void insertMessage(int linkNo, String senderId, String content) {
		insertMessage(linkNo, senderId, content, null, null, 0);
	}

	/** 첨부 메시지의 본문 앞에 붙는 말머리 (목록·알림 미리보기에서 파일임을 알린다) */
	public static final String MARK_FILE = "[파일] ";

	/**
	 * 파일을 첨부한 메시지를 저장한다 — chat_message 한 줄과 upload_file(use_kind = CHAT, target_no = 메시지 번호) 한 줄을
	 * 한 트랜잭션으로 넣는다. 반환 : 새 메시지 번호, 저장하지 못했으면 0.
	 * 본문은 "[파일] 원래이름" 이라 파일을 모르는 화면(대화방 목록 · 말풍선 미리보기)에서도 읽힌다.
	 */
	public int insertFileMessage(int linkNo, String senderId, String originName, String savedName, long fileSize) {
		return insertMessage(linkNo, senderId, MARK_FILE + originName, originName, savedName, fileSize);
	}

	private int insertMessage(int linkNo, String senderId, String content, String fileOrigin, String fileSaved, long fileSize) {
		int newNo = 0;
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String rateOf = null;          // 응답률을 다시 계산할 돌보미

		try {
			con = pool.getConnection();

			// 1) 메시지 인서트 (첨부가 있으면 파일 기록과 함께 한 번에 확정한다)
			boolean withFile = fileSaved != null;
			if (withFile) con.setAutoCommit(false);
			sql = "insert into chat_message (link_no, sender_id, content, read_yn, reg_date)"
			    + " values (?, ?, ?, 'N', now())";
			pstmt = con.prepareStatement(sql, java.sql.Statement.RETURN_GENERATED_KEYS);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, senderId);
			pstmt.setString(3, content);
			pstmt.executeUpdate();
			rs = pstmt.getGeneratedKeys();
			if (rs.next()) newNo = rs.getInt(1);
			rs.close();
			pstmt.close();
			if (withFile) {
				sql = "insert into upload_file (use_kind, target_no, member_id, origin_name, saved_name, file_size)"
				    + " values ('CHAT', ?, ?, ?, ?, ?)";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, newNo);
				pstmt.setString(2, senderId);
				pstmt.setString(3, fileOrigin);
				pstmt.setString(4, fileSaved);
				pstmt.setInt(5, (int) fileSize);
				pstmt.executeUpdate();
				pstmt.close();
				con.commit();
				con.setAutoCommit(true);
			}

			clearTyping(linkNo, senderId);                       // 보냈으니 "입력 중" 은 끝났다

			// 2) 돌보미가 답장한 경우: 응답률 갱신 체크
			// 해당 연결의 caregiver_id 확인
			sql = "select l.caregiver_id, l.started_by, r.member_id"
			    + "  from care_link l join care_request r on r.request_no = l.request_no"
			    + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();

			String caregiverId = null;
			String startedBy = null;
			String guardianId = null;
			if (rs.next()) {
				caregiverId = rs.getString(1);
				startedBy = rs.getString(2);
				guardianId = rs.getString(3);
			}
			rs.close();
			pstmt.close();

			// 상대방에게 새 메시지 알림 (NTF-02). 같은 대화방의 안 읽은 알림이 이미 있으면 또 만들지 않는다
			String partnerId = (caregiverId != null && caregiverId.equals(senderId)) ? guardianId : caregiverId;
			if (partnerId != null && !partnerId.equals(senderId)) {
				String url = "/care/chat.jsp?link_no=" + linkNo;
				sql = "select count(*) from alarm where member_id = ? and link_url = ? and read_yn = 'N'";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, partnerId);
				pstmt.setString(2, url);
				rs = pstmt.executeQuery();
				boolean already = rs.next() && rs.getInt(1) > 0;
				rs.close();
				pstmt.close();
				if (!already) {
					sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
					    + " values (?, 'MATCH', '새 문의·메시지가 도착했습니다.', ?, 'N', now())";
					pstmt = con.prepareStatement(sql);
					pstmt.setString(1, partnerId);
					pstmt.setString(2, url);
					pstmt.executeUpdate();
					pstmt.close();
				}
			}

			// 보호자가 시작(USER)한 문의에 돌보미가 답한 경우 응답률을 다시 계산한다 (연결을 돌려준 뒤에 계산한다)
			if (caregiverId != null && caregiverId.equals(senderId) && "USER".equals(startedBy)) rateOf = caregiverId;
		} catch (Exception e2) {
			if (fileSaved != null && con != null) { try { con.rollback(); con.setAutoCommit(true); } catch (Exception ex) {} newNo = 0; }
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		if (rateOf != null) updateResponseRate(rateOf);
		return newNo;
	}

	/**
	 * 대화방 첨부 파일 한 개 — 이 사람이 그 대화방의 당사자일 때만 돌려준다 (다른 사람은 null).
	 * 반환 : { origin_name, saved_name, file_size, link_no } 문자열 배열
	 */
	public String[] getChatFile(int fileNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String[] r = null;
		try {
			con = pool.getConnection();
			String sql = "select f.origin_name, f.saved_name, f.file_size, m.link_no"
			           + "  from upload_file f"
			           + "  join chat_message m on m.msg_no = f.target_no"
			           + "  join care_link l on l.link_no = m.link_no"
			           + "  join care_request q on q.request_no = l.request_no"
			           + " where f.file_no = ? and f.use_kind = 'CHAT' and (l.caregiver_id = ? or q.member_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, fileNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) r = new String[] { rs.getString(1), rs.getString(2), String.valueOf(rs.getInt(3)), String.valueOf(rs.getInt(4)) };
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return r;
	}

	/**
	 * 돌보미 응답률 다시 계산 — 보호자가 시작한 문의(started_by = USER) 중 돌보미가 한 마디라도 답한 건의 비율.
	 * 돌보미가 답할 때뿐 아니라 새 문의가 들어올 때도 부른다. 답하지 않은 문의가 쌓여도 비율이 그대로이면
	 * 응답률이 실제보다 높게 남아 추천 점수(신뢰와 응답)가 부풀려진다.
	 */
	public void updateResponseRate(String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "select count(distinct l.link_no) as total_inquiries,"
			    + "       count(distinct case when m.sender_id = ? then l.link_no end) as answered_inquiries"
			    + "  from care_link l"
			    + "  left join chat_message m on l.link_no = m.link_no"
			    + " where l.caregiver_id = ? and l.started_by = 'USER'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				int total = rs.getInt("total_inquiries");
				int answered = rs.getInt("answered_inquiries");
				int rate = (total > 0) ? (int) Math.round(((double) answered / total) * 100) : 100;
				rs.close();
				pstmt.close();

				sql = "update caregiver set response_rate = ? where member_id = ?";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, rate);
				pstmt.setString(2, caregiverId);
				pstmt.executeUpdate();
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 문의를 시작할 수 있는지 확인한다 (MAT-06).
	 * 반환 : 0 = 가능 / 1 = 내 요청서가 아니거나 모집 중이 아님 / 2 = 진행 중 연결이 한도를 넘음
	 * 한도는 한 요청서에 일반 회원 5개, 신뢰 등급이 주의(CAUTION)이면 3개다.
	 */
	public int checkInquiry(int requestNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = 1;

		try {
			con = pool.getConnection();
			sql = "select r.status, m.match_grade,"
			    + "       (select count(*) from care_link l where l.request_no = r.request_no"
			    + "           and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')) as link_cnt"
			    + "  from care_request r join member m on m.member_id = r.member_id"
			    + " where r.request_no = ? and r.member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			if (rs.next() && "RECRUIT".equals(rs.getString(1))) {
				int limit = "CAUTION".equals(rs.getString(2)) ? 3 : 5;
				result = (rs.getInt(3) >= limit) ? 2 : 0;
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/**
	 * 돌보미가 이 요청서의 보호자에게 먼저 문의할 수 있는지 (돌보미 → 보호자 문의).
	 * 반환 : 0 가능 / 1 문의를 받을 수 없는 요청서(모집 중 아님 · 제안 받기 꺼짐 · 내가 쓴 것)
	 *        2 이미 이 돌보미와 연결이 있음(이어진 대화방으로 보낸다) / 4 승인·활동 중인 돌보미가 아님(제한 등급 포함)
	 *        5 그 요청서의 진행 중 연결이 한도(일반 5개, 보호자 신뢰 등급이 주의이면 3개)에 참
	 * 문의에는 하루 한도를 두지 않는다. 제안(checkOffer)과 달리 "오늘 보낸 제안 10건" 도 세지 않는다.
	 */
	public int checkCaregiverInquiry(int requestNo, String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		int result = 1;

		try {
			con = pool.getConnection();

			String sql = "select count(*) from caregiver c join member m on m.member_id = c.member_id"
			           + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			           + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();
			boolean okCgv = rs.next() && rs.getInt(1) > 0;
			rs.close();
			pstmt.close();
			if (!okCgv) return 4;

			sql = "select g.match_grade,"
			    + "       (select count(*) from care_link l where l.request_no = r.request_no"
			    + "           and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')) as link_cnt,"
			    + "       (select count(*) from care_link l2 where l2.request_no = r.request_no and l2.caregiver_id = ?) as mine"
			    + "  from care_request r join member g on g.member_id = r.member_id"
			    + " where r.request_no = ? and r.status = 'RECRUIT' and r.offer_yn = 'Y' and r.member_id != ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setInt(2, requestNo);
			pstmt.setString(3, caregiverId);
			rs = pstmt.executeQuery();
			if (!rs.next()) return 1;
			int limit = "CAUTION".equals(rs.getString(1)) ? 3 : 5;
			int linkCnt = rs.getInt(2);
			boolean has = rs.getInt(3) > 0;
			if (has) return 2;
			result = (linkCnt >= limit) ? 5 : 0;
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 요청서와 돌보미 한 쌍의 연결 번호. 아직 없으면 0 */
	public int getLinkNo(int requestNo, String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int linkNo = 0;

		try {
			con = pool.getConnection();
			sql = "select link_no from care_link where request_no = ? and caregiver_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			if (rs.next()) linkNo = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return linkNo;
	}

	/** 문의 중(CHAT) 상태로 연결을 만든다. startedBy : USER(보호자가 시작) / CAREGIVER(돌보미가 시작) */
	public void insertLink(int requestNo, String caregiverId, String startedBy) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into care_link (request_no, caregiver_id, started_by, status, reg_date)"
			    + " values (?, ?, ?, 'CHAT', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			pstmt.setString(3, startedBy);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
		// 보호자가 새로 문의하면 답하지 않은 문의가 하나 늘어난 것이다 — 응답률에 바로 반영한다
		if ("USER".equals(startedBy)) updateResponseRate(caregiverId);
	}

	/* ═══════════════════════════════════════════════════════════════
	   매칭 대화방 목록 (화면 7-1)
	   role : GUARD(내가 요청서를 쓴 보호자인 대화) / CARE(내가 연결의 돌보미인 대화)
	   view : ACTIVE(진행 중인 대화) / UNREAD(안 읽은 메시지가 있는 진행 중 대화) / ENDED(종료된 대화)
	   sort : new(마지막 메시지가 최근인 순) / old(오래된 순)
	   종료된 대화의 기준은 MatchMgr 의 "대화방·매칭 상태 규칙" 과 같다.
	   상대 이름은 확정되기 전(취소된 뒤 포함)에는 가려서 담는다.
	   ═══════════════════════════════════════════════════════════════ */

	private static final String ENDED_SQL =
	      "(l.status in ('REJECTED', 'CLOSED')"
	    + " or (l.status in ('CHAT', 'OFFERED') and r.status <> 'RECRUIT')"
	    + " or (l.status = 'ACCEPTED' and (r.status = 'CANCELED' or (r.status = 'DONE' and r.rating is not null))))";

	private static final String FROM_ROOM =
	      "  from care_link l"
	    + "  join care_request r on r.request_no = l.request_no"
	    + "  join member cm on cm.member_id = l.caregiver_id"
	    + "  join member rm on rm.member_id = r.member_id";

	private static final String UNREAD_SQL =
	      "(select count(*) from chat_message c where c.link_no = l.link_no and c.sender_id <> ? and c.read_yn = 'N')";

	private String whereRoom(String role, String view) {
		String w = " where " + ("CARE".equals(role) ? "l.caregiver_id = ?" : "r.member_id = ?");
		if ("ENDED".equals(view)) return w + " and " + ENDED_SQL;
		w += " and not " + ENDED_SQL;
		if ("UNREAD".equals(view)) w += " and " + UNREAD_SQL + " > 0";
		return w;
	}

	public int countRoom(String memberId, String role, String view) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*)" + FROM_ROOM + whereRoom(role, view);
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			if ("UNREAD".equals(view)) pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 그 역할로 진행 중인 대화에서 아직 안 읽은 메시지 수 (탭에 보여 주는 숫자) */
	public int countUnreadMessage(String memberId, String role) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from chat_message c"
			    + "  join care_link l on l.link_no = c.link_no"
			    + "  join care_request r on r.request_no = l.request_no"
			    + " where c.sender_id <> ? and c.read_yn = 'N'"
			    + "   and " + ("CARE".equals(role) ? "l.caregiver_id = ?" : "r.member_id = ?")
			    + "   and not " + ENDED_SQL;
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	public Vector<CareLinkBean> listRoom(String memberId, String role, String view, String sort, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareLinkBean> vlist = new Vector<CareLinkBean>();

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.started_by, l.status,"
			    + "       l.offer_start, l.offer_end, l.offer_pay, l.offer_date, l.reg_date,"
			    + "       case when l.caregiver_id = ? then rm.name else cm.name end as partner_name,"
			    + "       r.status as req_status, ifnull(r.rating, 0) as rating,"
			    + "       " + UNREAD_SQL + " as unread,"
			    + "       ifnull((select max(c.reg_date) from chat_message c where c.link_no = l.link_no), l.reg_date) as last_date,"
			    + "       (select c2.content from chat_message c2 where c2.link_no = l.link_no"
			    + "         order by c2.reg_date desc, c2.msg_no desc limit 1) as last_msg,"
			    + "       r.target_type, r.gu"
			    + FROM_ROOM + whereRoom(role, view)
			    + ("old".equals(sort) ? " order by 15, 1" : " order by 15 desc, 1 desc")
			    + " limit ?, ?";
			pstmt = con.prepareStatement(sql);
			int k = 1;
			pstmt.setString(k++, memberId);                               // partner_name
			pstmt.setString(k++, memberId);                               // unread
			pstmt.setString(k++, memberId);                               // where 역할
			if ("UNREAD".equals(view)) pstmt.setString(k++, memberId);    // where 안 읽음
			pstmt.setInt(k++, start);
			pstmt.setInt(k++, cnt);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareLinkBean b = new CareLinkBean();
				b.setLinkNo(rs.getInt(1));
				b.setRequestNo(rs.getInt(2));
				b.setCaregiverId(rs.getString(3));
				b.setStartedBy(rs.getString(4));
				b.setStatus(rs.getString(5));
				b.setOfferStart(rs.getString(6));
				b.setOfferEnd(rs.getString(7));
				b.setOfferPay(rs.getInt(8));
				b.setOfferDate(rs.getString(9));
				b.setRegDate(rs.getString(10));
				b.setRequestStatus(rs.getString(12));
				b.setRating(rs.getInt(13));
				b.setUnreadCount(rs.getInt(14));
				b.setLastDate(rs.getString(15));
				b.setLastMsg(rs.getString(16));
				b.setTargetType(rs.getString(17));
				b.setGu(rs.getString(18));
				String name = rs.getString(11);
				b.setCaregiverName(MatchMgr.isDisclosed(b.getStatus(), b.getRequestStatus()) ? name : MatchMgr.maskName(name));
				vlist.addElement(b);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 종료된 대화인지 (메시지를 보낼 수 없다) */
	public boolean isRoomEnded(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean ended = true;       // 못 찾으면 보낼 수 없는 방으로 본다

		try {
			con = pool.getConnection();
			sql = "select " + ENDED_SQL + FROM_ROOM + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (rs.next()) ended = rs.getInt(1) > 0;
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return ended;
	}

	/** 내가 보낸 메시지 중 상대가 아직 안 읽은 것의 번호 (대화방에서 말풍선 옆 "1" 을 표시하고 지우는 데 쓴다) */
	public Vector<Integer> listUnreadMine(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<Integer> vlist = new Vector<Integer>();

		try {
			con = pool.getConnection();
			sql = "select msg_no from chat_message where link_no = ? and sender_id = ? and read_yn = 'N' order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(Integer.valueOf(rs.getInt(1)));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 내가 방금 보낸 메시지의 번호 (가장 큰 번호). 없으면 0 */
	public int lastMsgNoBy(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int no = 0;

		try {
			con = pool.getConnection();
			sql = "select ifnull(max(msg_no), 0) from chat_message where link_no = ? and sender_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) no = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return no;
	}
}
