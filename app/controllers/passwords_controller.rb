# Tela de definir senha, aberta por um link com token. Não há "esqueci a senha"
# por e-mail: são poucas contas, e o dono troca com `bin/rails denfis:senha`.
# Quem usa este link é o primeiro acesso da versão de Windows
# (lib/tasks/prototipo.rake).
class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Senha alterada. Entre com a nova senha."
    else
      redirect_to edit_password_path(params[:token]), alert: "As senhas não conferem, ou a senha é curta demais (mínimo #{User::MINIMUM_PASSWORD_LENGTH} caracteres)."
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_session_path, alert: "O link para definir a senha é inválido ou expirou."
    end
end
