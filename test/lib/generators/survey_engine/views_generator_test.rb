require "test_helper"
require "generators/survey_engine/views_generator"
require "generators/survey_engine/helpers_generator"

module SurveyEngine
  class ViewsGeneratorTest < Rails::Generators::TestCase
    tests SurveyEngine::Generators::ViewsGenerator
    destination File.expand_path("../../../../tmp/generators/views", __dir__)
    setup :prepare_destination

    GEM_ROOT = File.expand_path("../../../..", __dir__)

    def gem_file(path)
      File.read(File.join(GEM_ROOT, path))
    end

    # Hasta 0.1.22 copiaba plantillas guardadas aparte, atrasadas desde agosto de 2025: la vista
    # answer no traía las preguntas de ranking. Ahora cada archivo copiado es idéntico al real.
    test "copia las vistas reales de la gema, todas" do
      run_generator

      vistas = Dir.chdir(GEM_ROOT) { Dir["app/views/survey_engine/**/*.erb"] }
      assert_operator vistas.size, :>=, 6
      vistas.each do |vista|
        assert_file vista do |content|
          assert_equal gem_file(vista), content, "#{vista} no es la vista real de la gema"
        end
      end
      assert_file "app/views/survey_engine/surveys/answer.html.erb", /survey-ranking-container/
    end

    test "copia la hoja de estilos real en la ruta que reemplaza a la de la gema" do
      run_generator

      css = "app/assets/stylesheets/survey_engine/application.css"
      assert_file css do |content|
        assert_equal gem_file(css), content
      end
      assert_no_file "app/assets/stylesheets/survey_engine.css"
    end

    test "copia los helpers con el generador de helpers" do
      run_generator

      assert_file "app/helpers/survey_engine/conditional_flow_helper.rb", /CUSTOMIZED HELPER/
      assert_file "app/helpers/survey_engine/application_helper.rb", /CUSTOMIZED HELPER/
    end
  end
end
