require_relative "boot"

# Só o que o app usa. Ficam de fora Active Storage, Action Cable, Action Text,
# Action Mailbox e Action Mailer (o app não envia e-mail). Para ter anexos um
# dia, religue "active_storage/engine".
require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
#
# O grupo assets (Tailwind) só serve para compilar o CSS: carrega em
# desenvolvimento e teste, ou quando o build pede com BUILD_ASSETS=1.
Bundler.require(*Rails.groups(assets: %w[development test]), *(ENV["BUILD_ASSETS"] ? [ :assets ] : []))

module Denfis
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # pt-BR é o idioma do app. Os nomes de mês e dia precisam vir de um arquivo
    # de locale, e não de store_translations num initializer: o I18n faz reload!
    # em desenvolvimento e descarta tudo que não esteja no load_path.
    config.i18n.default_locale = :"pt-BR"
    config.i18n.fallbacks = [ :en ]

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
