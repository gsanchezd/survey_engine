require "test_helper"

module SurveyEngine
  # Quién puede responder: sólo quien tiene participante en la encuesta (la invitación) y todavía
  # no la completó, lo mismo que exige la acción answer. Hasta 0.1.23 submit_answer no lo revisaba:
  # sin invitación reventaba con NoMethodError y quien ya la había completado podía reescribir sus
  # respuestas y volver a completarla.
  class PermisoParaResponderTest < ActionDispatch::IntegrationTest
    NADA_SE_GUARDA = %w[SurveyEngine::Participant.count SurveyEngine::Response.count SurveyEngine::Answer.count].freeze

    setup do
      @user = User.create!(email: "invitado@example.com", password: "password123")
      sign_in @user

      text_type = QuestionType.find_or_create_by!(name: "text") do |qt|
        qt.allows_options = false
        qt.allows_multiple_selections = false
      end
      template = SurveyTemplate.create!(name: "Permisos #{SecureRandom.hex(4)}", is_active: true)
      @survey = Survey.create!(title: "Encuesta", survey_template: template, is_active: true, global: true)
      @question = template.questions.create!(title: "¿Qué tal?", question_type: text_type,
                                             is_required: true, order_position: 1)
    end

    def enviar(texto, completar: false)
      params = { answers: { @question.id.to_s => { text_answer: texto } } }
      params[:complete_survey] = "1" if completar
      post survey_engine.submit_answer_survey_path(@survey), params: params
    end

    test "sin participante no se puede responder, ni guardar ni completar" do
      assert_no_difference NADA_SE_GUARDA do
        enviar("Sin invitación")
        enviar("Sin invitación", completar: true)
      end

      assert_redirected_to survey_engine.survey_path(@survey)
      assert_equal "No tienes invitación para responder esta encuesta", flash[:alert]
    end

    test "sin participante, completar sin respuestas redirige en vez de reventar" do
      assert_no_difference NADA_SE_GUARDA do
        post survey_engine.submit_answer_survey_path(@survey), params: { complete_survey: "1" }
      end

      assert_redirected_to survey_engine.survey_path(@survey)
    end

    test "quien ya completó la encuesta no puede cambiar sus respuestas" do
      participant = Participant.create!(survey: @survey, email: @user.email)
      enviar("La original", completar: true)
      assert participant.reload.completed?
      completada_el = participant.response.reload.completed_at

      enviar("Cambiada después")
      enviar("Y completada otra vez", completar: true)

      assert_redirected_to survey_engine.completed_survey_path(@survey)
      assert_equal "Ya has completado esta encuesta", flash[:alert]
      assert_equal "La original", participant.response.answers.find_by(question: @question).text_answer
      assert_equal completada_el, participant.response.reload.completed_at
    end

    # Hasta 0.1.23 sólo encontraba la respuesta si antes se había pasado por el GET de answer, que
    # la crea: con el formulario dentro de otra página (como en empieza2) se perdía lo enviado.
    test "un invitado que no completó puede responder aunque no haya abierto antes el formulario" do
      participant = Participant.create!(survey: @survey, email: @user.email)

      enviar("Mi respuesta", completar: true)

      assert_redirected_to survey_engine.completed_survey_path(@survey)
      assert participant.reload.completed?
      assert_equal "Mi respuesta", participant.response.answers.find_by(question: @question).text_answer
    end
  end
end
