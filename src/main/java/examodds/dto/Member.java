package examodds.dto;

/** 회원 JavaBeans. 회원가입 폼의 name 속성과 프로퍼티 이름을 맞춰 jsp:setProperty property="*" 로 받는다. */
public class Member {
    private String id;
    private String password;
    private String passwordConfirm;
    private String name;
    private String email;
    private String role = "USER";

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getPassword() { return password; }
    public void setPassword(String password) { this.password = password; }
    public String getPasswordConfirm() { return passwordConfirm; }
    public void setPasswordConfirm(String passwordConfirm) { this.passwordConfirm = passwordConfirm; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }
    public String getRole() { return role; }
    public void setRole(String role) { this.role = role; }
}
