-- 출제각(ExamOdds) 스키마. MySQL 8.0, utf8mb4
DROP DATABASE IF EXISTS ExamOddsDB;
CREATE DATABASE ExamOddsDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE ExamOddsDB;

CREATE TABLE member (
  id         VARCHAR(12)  NOT NULL PRIMARY KEY,
  password   CHAR(64)     NOT NULL,                       -- SHA-256 hex
  name       VARCHAR(30)  NOT NULL,
  email      VARCHAR(100) NOT NULL,
  role       ENUM('USER','ADMIN') NOT NULL DEFAULT 'USER',
  created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE course (
  course_id   INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(60) NOT NULL,
  semester    VARCHAR(10) NOT NULL,
  invite_code CHAR(6)     NOT NULL UNIQUE
);

-- 수강 = 과목별 포인트 지갑
CREATE TABLE enrollment (
  member_id VARCHAR(12) NOT NULL,
  course_id INT         NOT NULL,
  points    INT         NOT NULL DEFAULT 1000,
  joined_at DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (member_id, course_id),
  FOREIGN KEY (member_id) REFERENCES member(id),
  FOREIGN KEY (course_id) REFERENCES course(course_id)
);

CREATE TABLE exam (
  exam_id    INT AUTO_INCREMENT PRIMARY KEY,
  course_id  INT          NOT NULL,
  title      VARCHAR(60)  NOT NULL,
  exam_at    DATETIME     NOT NULL,                       -- 시험 시작 = 마감 상한
  created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (course_id) REFERENCES course(course_id)
);

CREATE TABLE market (
  market_id        INT AUTO_INCREMENT PRIMARY KEY,
  exam_id          INT          NOT NULL,
  creator_id       VARCHAR(12)  NOT NULL,
  type             ENUM('YESNO','CHOICE','RANGE') NOT NULL,
  question         VARCHAR(100) NOT NULL,
  cond_target      VARCHAR(100) NOT NULL,                 -- 판정 템플릿: 대상
  cond_rule        VARCHAR(200) NOT NULL,                 -- 조건
  cond_evidence    VARCHAR(100) NOT NULL,                 -- 판정 근거
  close_at         DATETIME     NOT NULL,
  status           ENUM('OPEN','CLOSED','PROPOSED','DISPUTED','SETTLED','VOID','HIDDEN') NOT NULL DEFAULT 'OPEN',
  result_option_id INT          NULL,                     -- market_option 과 서로 참조하므로 FK 를 걸지 않는다
  report_count     INT          NOT NULL DEFAULT 0,
  created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (exam_id)    REFERENCES exam(exam_id),
  FOREIGN KEY (creator_id) REFERENCES member(id),
  INDEX idx_market_exam (exam_id, status)
);

CREATE TABLE market_option (
  option_id INT AUTO_INCREMENT PRIMARY KEY,
  market_id INT          NOT NULL,
  label     VARCHAR(60)  NOT NULL,                        -- YES / NO / ETC / GTE:30 / LT:30 / 학생 입력
  q         INT          NOT NULL DEFAULT 0,              -- 팔린 주식 수 (LMSR 입력값)
  sort_no   INT          NOT NULL,
  FOREIGN KEY (market_id) REFERENCES market(market_id) ON DELETE CASCADE
);

CREATE TABLE trade (
  trade_id   INT AUTO_INCREMENT PRIMARY KEY,
  market_id  INT         NOT NULL,
  option_id  INT         NOT NULL,
  member_id  VARCHAR(12) NOT NULL,
  shares     INT         NOT NULL,
  cost       INT         NOT NULL,                        -- 실제 차감 P
  prob_after DOUBLE      NOT NULL,                        -- 거래 직후 확률 (가격 그래프용)
  memo       VARCHAR(100) NULL,                           -- 근거 한 줄
  created_at DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (market_id) REFERENCES market(market_id) ON DELETE CASCADE,
  FOREIGN KEY (member_id) REFERENCES member(id),
  INDEX idx_trade_market (market_id, member_id)
);

CREATE TABLE resolution (
  resolution_id INT AUTO_INCREMENT PRIMARY KEY,
  market_id     INT          NOT NULL,
  proposer_id   VARCHAR(12)  NOT NULL,
  option_id     INT          NOT NULL,
  evidence      VARCHAR(255) NOT NULL,                    -- upload/evidence/ 아래 파일명
  note          VARCHAR(200) NULL,
  deadline      DATETIME     NOT NULL,                    -- 제안 + 24시간
  status        ENUM('PENDING','ACCEPTED','REJECTED') NOT NULL DEFAULT 'PENDING',
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (market_id)   REFERENCES market(market_id) ON DELETE CASCADE,
  FOREIGN KEY (proposer_id) REFERENCES member(id)
);

-- PK 가 (제안, 회원) 이라 1인 1회가 DB 에서 강제된다
CREATE TABLE dispute (
  resolution_id INT         NOT NULL,
  member_id      VARCHAR(12) NOT NULL,
  reason         VARCHAR(200) NOT NULL,
  created_at     DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (resolution_id, member_id),
  FOREIGN KEY (resolution_id) REFERENCES resolution(resolution_id) ON DELETE CASCADE,
  FOREIGN KEY (member_id)     REFERENCES member(id)
);

CREATE TABLE report (
  market_id  INT         NOT NULL,
  member_id  VARCHAR(12) NOT NULL,
  reason     ENUM('UNJUDGEABLE','OBVIOUS','DUPLICATE','INAPPROPRIATE') NOT NULL,
  created_at DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (market_id, member_id),
  FOREIGN KEY (market_id) REFERENCES market(market_id) ON DELETE CASCADE,
  FOREIGN KEY (member_id) REFERENCES member(id)
);
