# 출제각 (examodds) - 빌드 / DB / Tomcat 배포
#
#   make           DB 기동 + 빌드 + Tomcat 기동 + 배포 + 접속 확인 (= make run)
#   make build     자바 컴파일 후 build/webapp 에 배포 구조 생성
#   make deploy    build 결과를 Tomcat 에 반영 (업로드 파일은 보존)
#   make sync      JSP/CSS/JS 만 바로 반영 (재컴파일 없음)
#   make db        MySQL 컨테이너 기동, 테이블이 없으면 schema/seed 실행
#   make db-reset  DB 를 지우고 schema/seed 다시 실행 (데이터 삭제됨)
#   make stop      Tomcat 중지 (MySQL 컨테이너는 그대로 둠)
#   make undeploy  Tomcat 에서 examodds 제거 (업로드 파일도 삭제됨)
#   make status    접속 상태 확인
#   make logs      Tomcat 로그
#   make clean     build/ 삭제

APP         := examodds
TOMCAT_HOME ?= /opt/tomcat
PORT        ?= 8085
DEPLOY_DIR  := $(TOMCAT_HOME)/webapps/$(APP)
URL         := http://localhost:$(PORT)/$(APP)/

SRC_JAVA    := src/main/java
WEBAPP      := src/main/webapp
OUT         := build/webapp
CLASSES     := $(OUT)/WEB-INF/classes
CP          := $(TOMCAT_HOME)/lib/servlet-api.jar:$(WEBAPP)/WEB-INF/lib/*

# 3306 포트의 MySQL 8.0 컨테이너를 lostfound 와 함께 쓴다 (DB 이름만 다름). 따로 쓰려면 make DB_CONTAINER=이름 PORT=...
DB_CONTAINER ?= lostfound-mysql
DB_PASS      := 1234
MYSQL         = docker exec -i -e MYSQL_PWD=$(DB_PASS) $(DB_CONTAINER) mysql -h127.0.0.1 -uroot --default-character-set=utf8mb4

.PHONY: run build deploy sync db db-up db-reset tomcat wait status stop undeploy logs clean

run:
	@$(MAKE) --no-print-directory db
	@$(MAKE) --no-print-directory deploy
	@$(MAKE) --no-print-directory tomcat
	@$(MAKE) --no-print-directory wait

build:
	rm -rf build
	mkdir -p $(CLASSES)
	cp -r $(WEBAPP)/. $(OUT)/
	javac --release 17 -encoding UTF-8 -cp "$(CP)" -d $(CLASSES) $$(find $(SRC_JAVA) -name '*.java')
	cd $(SRC_JAVA) && find . -name '*.properties' -exec cp --parents {} $(CURDIR)/$(CLASSES)/ \;

# war 대신 펼친 디렉터리로 배포한다. 재배포해도 upload/ 의 업로드 파일이 지워지지 않는다.
deploy: build
	mkdir -p $(DEPLOY_DIR)/upload
	rsync -a --delete --exclude '/upload/' $(OUT)/ $(DEPLOY_DIR)/
	rsync -a $(OUT)/upload/ $(DEPLOY_DIR)/upload/
	touch $(DEPLOY_DIR)/WEB-INF/web.xml
	@echo "배포 완료 -> $(DEPLOY_DIR)"

sync:
	@test -d $(DEPLOY_DIR) || { echo "먼저 make 를 실행하세요."; exit 1; }
	rsync -a --exclude '/WEB-INF/' --exclude '/upload/' $(WEBAPP)/ $(DEPLOY_DIR)/
	@echo "JSP/CSS/JS 반영 완료"

db-up:
	@if docker container inspect $(DB_CONTAINER) >/dev/null 2>&1; then \
		docker start $(DB_CONTAINER) >/dev/null; \
	else \
		docker run -d --name $(DB_CONTAINER) -e MYSQL_ROOT_PASSWORD=$(DB_PASS) -e TZ=Asia/Seoul \
			-p 127.0.0.1:3306:3306 -v $(DB_CONTAINER)-data:/var/lib/mysql mysql:8.0 >/dev/null; \
	fi
	@echo "MySQL 준비 대기..."
	@for i in $$(seq 1 90); do $(MYSQL) -e 'SELECT 1' >/dev/null 2>&1 && exit 0; sleep 1; done; \
		echo "MySQL 이 기동되지 않았습니다: docker logs $(DB_CONTAINER)"; exit 1

# 샘플 데이터까지 들어간 경우에만 초기화를 건너뛴다.
db: db-up
	@if [ "$$($(MYSQL) -N -e 'SELECT COUNT(*) > 0 FROM ExamOddsDB.member' 2>/dev/null)" = "1" ]; then \
		echo "DB 준비 완료 (기존 데이터 유지)"; \
	else \
		$(MAKE) --no-print-directory db-reset; \
	fi

db-reset: db-up
	$(MYSQL) -e 'DROP DATABASE IF EXISTS ExamOddsDB'
	$(MYSQL) < db/schema.sql
	$(MYSQL) ExamOddsDB < db/seed.sql
	@echo "DB 초기화 완료"

tomcat:
	@systemctl is-active --quiet tomcat || { echo "Tomcat 시작"; systemctl start tomcat; }

wait:
	@for i in $$(seq 1 60); do \
		code=$$(curl -s -o /dev/null -w '%{http_code}' $(URL)main.jsp); \
		[ "$$code" = "200" ] && { echo "실행 중: $(URL)"; exit 0; }; \
		sleep 1; \
	done; echo "응답 확인 실패 (HTTP $$code). make logs 로 확인하세요."; exit 1

status:
	@curl -s -o /dev/null -w "$(URL)main.jsp -> %{http_code}\n" $(URL)main.jsp || true

stop:
	-systemctl stop tomcat
	@echo "MySQL 컨테이너($(DB_CONTAINER))는 lostfound 와 같이 쓰므로 멈추지 않는다"

undeploy:
	rm -rf $(DEPLOY_DIR)

logs:
	journalctl -u tomcat -n 100 -f

clean:
	rm -rf build
