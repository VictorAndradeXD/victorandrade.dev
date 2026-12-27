# Versão de Windows (packaging/windows): a mesma app de produção, rodando na
# máquina de uma pessoa só, em http://localhost, sem proxy na frente.
require_relative "production"

Rails.application.configure do
  # Não há TLS em localhost. Com o force_ssl de produção, o primeiro acesso
  # seria redirecionado para um https://localhost que não existe.
  config.assume_ssl = false
  config.force_ssl  = false

  config.hosts = [ "localhost", "127.0.0.1" ]
end
