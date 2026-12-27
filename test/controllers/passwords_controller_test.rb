require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "não existe pedido de recuperação por e-mail" do
    get "/passwords/new"
    assert_response :not_found

    post "/passwords", params: { email_address: @user.email_address }
    assert_response :not_found

    get new_session_path
    assert_select "a", text: /esqueci/i, count: 0
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "link para definir a senha é inválido"
  end

  test "update" do
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "senha-nova-valida", password_confirmation: "senha-nova-valida" }
      assert_redirected_to new_session_path
    end

    follow_redirect!
    assert_notice "Senha alterada"
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "senha-longa-o-suficiente", password_confirmation: "outra-completamente" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_notice "senhas não conferem"
  end

  test "update rejeita senha abaixo do mínimo" do
    token = @user.password_reset_token

    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "curta", password_confirmation: "curta" }
      assert_redirected_to edit_password_path(token)
    end
  end

  private
    # Pelo id, não pela tag: o gerador assumia <div>, e o layout usa <p>.
    # Aceita notice e alert — algumas destas mensagens são de erro.
    def assert_notice(text)
      assert_select "#notice, #alert", /#{Regexp.escape(text)}/
    end
end
