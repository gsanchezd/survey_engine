require "rails/generators/base"

module SurveyEngine
  module Generators
    # Copia el controller real de la gema a la misma ruta en la app, donde lo reemplaza. Hasta
    # 0.1.23 copiaba una plantilla guardada aparte que se había quedado atrás (198 líneas de
    # diferencia), sin la validación de que la pregunta sea de la encuesta ni el chequeo de
    # invitación de submit_answer.
    class ControllersGenerator < Rails::Generators::Base
      source_root File.expand_path("../../../..", __dir__)

      desc "Copies SurveyEngine controller to your application for customization"

      CONTROLLER = "app/controllers/survey_engine/surveys_controller.rb"

      def copy_controllers
        copy_file CONTROLLER, CONTROLLER
      end

      def add_customization_notes
        say "\n💡 Controller Customization:", :cyan
        say "   - The controller now lives in your app and replaces the gem's one", :cyan
        say "   - Gem updates to the controller no longer reach it: to bring them in, run", :cyan
        say "     this generator again with --force (your customizations will be overwritten)", :cyan
        say "   - All SurveyEngine models are available (Survey, Question, etc.)", :cyan
        say "\n   To also customize views, run: rails generate survey_engine:views", :cyan
      end
    end
  end
end
