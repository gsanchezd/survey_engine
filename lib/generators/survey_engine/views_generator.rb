require "rails/generators"

module SurveyEngine
  module Generators
    # Copia las vistas, los helpers y la hoja de estilos de la gema a la app, en las mismas rutas,
    # donde reemplazan a los de la gema. Copia los archivos reales y no plantillas guardadas aparte:
    # hasta 0.1.22 copiaba plantillas que nadie actualizaba desde agosto de 2025 (la vista answer
    # no mostraba las preguntas de ranking) y dejaba el CSS en una ruta que nada enlazaba.
    class ViewsGenerator < Rails::Generators::Base
      desc "Copy SurveyEngine views, helpers and stylesheet to your application"

      source_root File.expand_path("../../..", __dir__)

      VIEWS_DIR = "app/views/survey_engine"
      STYLESHEET = "app/assets/stylesheets/survey_engine/application.css"

      def copy_views
        directory VIEWS_DIR, VIEWS_DIR
      end

      def copy_helpers
        invoke "survey_engine:helpers"
      end

      def copy_stylesheet
        copy_file STYLESHEET, STYLESHEET
      end

      def show_instructions
        say ""
        say "Views, helpers, and styles generated successfully!", :green
        say ""
        say "Files generated (they replace the gem's ones in your application):", :blue
        say "  - Views: #{VIEWS_DIR}/"
        say "  - Helpers: app/helpers/survey_engine/"
        say "  - Stylesheet: #{STYLESHEET}"
        say ""
        say "The engine layout links the stylesheet; if you use your own layout, add:", :blue
        say "  <%= stylesheet_link_tag 'survey_engine/application' %>"
        say ""
        say "To bring in later gem changes, run the generator again with --force", :blue
        say "(your customizations will be overwritten)."
      end
    end
  end
end
