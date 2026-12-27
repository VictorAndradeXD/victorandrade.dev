namespace :denfis do
  desc "Cria acesso ao Denfis. EMAIL=pessoa@exemplo.com [SENHA=...]"
  task acesso: :environment do
    email = ENV["EMAIL"].presence&.strip&.downcase
    abort "Informe o e-mail: EMAIL=pessoa@exemplo.com bin/rails denfis:acesso" if email.blank?

    if (user = User.find_by(email_address: email))
      user.update!(denfis_access: true)
      puts "Acesso ao Denfis concedido a #{email}. Senha mantida."
      next
    end

    # Sem SENHA, gera uma aleatória e imprime UMA vez — o digest é Argon2id e
    # não há como recuperá-la depois.
    password = ENV["SENHA"].presence || SecureRandom.alphanumeric(16)

    User.create!(
      email_address: email,
      password: password, password_confirmation: password,
      denfis_access: true,
      accounting_access: false     # convidado não vê o módulo contábil
    )

    puts "Usuário criado: #{email}"
    puts "Senha: #{password}" if ENV["SENHA"].blank?
    puts "As finanças dele são separadas das suas — o Denfis escopa tudo por usuário."
  end

  # Substitui o "esqueci a senha" por e-mail. Um UPDATE direto no banco não
  # serve: a coluna guarda o hash Argon2id, não a senha.
  desc "Troca a senha de um usuário e desbloqueia a conta. EMAIL=... [SENHA=...]"
  task senha: :environment do
    email = ENV["EMAIL"].presence&.strip&.downcase
    abort "Informe o e-mail: EMAIL=pessoa@exemplo.com bin/rails denfis:senha" if email.blank?

    user = User.find_by(email_address: email)
    abort "Usuário #{email} não encontrado." if user.nil?

    password = ENV["SENHA"].presence || SecureRandom.alphanumeric(16)
    unless user.update(password: password, password_confirmation: password, failed_attempts: 0, locked_until: nil)
      abort "Senha não alterada: #{user.errors.full_messages.to_sentence}"
    end
    user.sessions.destroy_all

    puts "Senha de #{email} alterada. As sessões abertas foram encerradas."
    puts "Senha: #{password}" if ENV["SENHA"].blank?
  end
end
