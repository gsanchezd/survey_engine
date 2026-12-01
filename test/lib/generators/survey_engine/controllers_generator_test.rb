require "test_helper"
require "generators/survey_engine/controllers/controllers_generator"

module SurveyEngine
  class ControllersGeneratorTest < Rails::Generators::TestCase
    tests SurveyEngine::Generators::ControllersGenerator
    destination File.expand_path("../../../../tmp/generators/controllers", __dir__)
    setup :prepare_destination

    # Hasta 0.1.23 copiaba una plantilla atrasada, sin el chequeo de invitación de submit_answer.
    test "copia el controller real de la gema" do
      run_generator

      controller = "app/controllers/survey_engine/surveys_controller.rb"
      real = File.read(File.expand_path("../../../../#{controller}", __dir__))
      assert_file controller do |content|
        assert_equal real, content
        assert_match "participant_que_puede_responder", content
      end
    end
  end
end
