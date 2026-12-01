require "rails/generators"

module SurveyEngine
  module Generators
    # Copia los helpers de la gema (app/helpers/survey_engine) a la app, donde reemplazan a los de
    # la gema y se pueden personalizar. Copia los archivos reales y no una plantilla guardada aparte:
    # hasta 0.1.22 el generador de vistas copiaba plantillas que nadie actualizaba, y entregaba un
    # conditional_flow_helper con 400 líneas de JavaScript que la gema ya había sacado.
    class HelpersGenerator < Rails::Generators::Base
      desc "Export SurveyEngine helpers to your application for customization"

      source_root File.expand_path("../../..", __dir__)

      class_option :helpers, type: :array, default: [],
                   desc: "Helpers to export (application, conditional_flow). Default: all"

      HELPERS_DIR = "app/helpers/survey_engine"

      def export_helpers
        selected_helpers.each do |name|
          file = "#{HELPERS_DIR}/#{name}_helper.rb"
          copy_file file, file do |content|
            add_customization_notice(content, "#{name.camelize}Helper")
          end
        end
      end

      def show_instructions
        say ""
        say "SurveyEngine helpers exported to #{HELPERS_DIR}/", :green
        say "They replace the gem's helpers in your application. To bring in later gem changes,"
        say "run the generator again with --force (your customizations will be overwritten)."
        say ""
      end

      private

      def available_helpers
        Dir[File.join(self.class.source_root, HELPERS_DIR, "*_helper.rb")]
          .map { |path| File.basename(path, "_helper.rb") }
          .sort
      end

      def selected_helpers
        requested = options[:helpers].map(&:to_s)
        return available_helpers if requested.empty? || requested.include?("all")

        unknown = requested - available_helpers
        say "Unknown helpers ignored: #{unknown.join(', ')}", :yellow if unknown.any?
        requested & available_helpers
      end

      def add_customization_notice(content, helper_name)
        notice = <<~NOTICE

          #
          # CUSTOMIZED HELPER - Exported from SurveyEngine #{SurveyEngine::VERSION}
          #
          # This #{helper_name} replaces the gem's one in your application. You can modify it
          # as needed. To update it with gem changes: rails generate survey_engine:helpers --force
          #
        NOTICE
        notice = notice.gsub(/^(?=.)/, "  ")

        content.sub(/(module\s+SurveyEngine\s*\n)/) { "#{Regexp.last_match(1)}#{notice}" }
      end
    end
  end
end
