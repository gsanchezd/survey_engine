require "test_helper"
require "generators/survey_engine/helpers_generator"

module SurveyEngine
  class HelpersGeneratorTest < Rails::Generators::TestCase
    tests SurveyEngine::Generators::HelpersGenerator
    destination File.expand_path("../../../../tmp/generators/helpers", __dir__)
    setup :prepare_destination

    GEM_HELPERS = File.expand_path("../../../../app/helpers/survey_engine", __dir__)

    # El archivo copiado es el helper real más el aviso: sacando el aviso, tiene que ser idéntico.
    def assert_copia_del_helper_real(name)
      assert_file "app/helpers/survey_engine/#{name}_helper.rb" do |content|
        assert_match "CUSTOMIZED HELPER - Exported from SurveyEngine #{SurveyEngine::VERSION}", content
        sin_aviso = content.sub(/\A(module SurveyEngine\n)\n(?: *#.*\n)+/, '\1')
        assert_equal File.read(File.join(GEM_HELPERS, "#{name}_helper.rb")), sin_aviso
      end
    end

    test "copia todos los helpers reales de la gema" do
      run_generator

      assert_copia_del_helper_real("application")
      assert_copia_del_helper_real("conditional_flow")
    end

    test "--helpers copia sólo los pedidos e ignora los que no existen" do
      run_generator %w[--helpers conditional_flow no_existe]

      assert_copia_del_helper_real("conditional_flow")
      assert_no_file "app/helpers/survey_engine/application_helper.rb"
      assert_no_file "app/helpers/survey_engine/no_existe_helper.rb"
    end
  end
end
