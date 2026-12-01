require "test_helper"

module SurveyEngine
  class AnswerTest < ActiveSupport::TestCase
    def setup
      @survey_template = SurveyTemplate.create!(name: "Test Template #{SecureRandom.hex(4)}", is_active: true)
      @survey = Survey.create!(title: "Test Survey #{SecureRandom.hex(4)}", survey_template: @survey_template)
      @participant = Participant.create!(survey: @survey, email: "test@example.com")
      @response = Response.create!(survey: @survey, participant: @participant)
      @question_type = QuestionType.create!(name: "text_#{SecureRandom.hex(4)}", allows_options: false, allows_multiple_selections: false)
      @question = Question.create!(
        survey_template: @survey_template,
        question_type: @question_type,
        title: "Test Question",
        order_position: 1
      )
    end

    # Basic validations
    test "should require response" do
      answer = Answer.new(question: @question, text_answer: "Test")
      assert_invalid answer
      assert_validation_error answer, :response_id
    end

    test "should require question" do
      answer = Answer.new(response: @response, text_answer: "Test")
      assert_invalid answer
      assert_validation_error answer, :question_id
    end

    test "should require unique response-question combination" do
      Answer.create!(response: @response, question: @question, text_answer: "First answer")

      duplicate = Answer.new(response: @response, question: @question, text_answer: "Second answer")
      assert_invalid duplicate
      assert_validation_error duplicate, :response_id
    end

    # Associations
    test "should belong to response" do
      association = Answer.reflect_on_association(:response)
      assert_equal :belongs_to, association.macro
    end

    test "should belong to question" do
      association = Answer.reflect_on_association(:question)
      assert_equal :belongs_to, association.macro
    end

    test "should have many answer_options" do
      association = Answer.reflect_on_association(:answer_options)
      assert_equal :has_many, association.macro
      assert_equal :destroy, association.options[:dependent]
    end

    # Content validation
    test "should require some form of content" do
      answer = Answer.new(response: @response, question: @question)
      assert_invalid answer
      assert_validation_error answer, :base
    end

    test "should accept text answer" do
      answer = Answer.new(response: @response, question: @question, text_answer: "Test answer")
      assert answer.valid?
    end

    test "should accept numeric answer" do
      answer = Answer.new(response: @response, question: @question, numeric_answer: 42)
      assert answer.valid?
    end

    test "should accept boolean answer" do
      answer = Answer.new(response: @response, question: @question, boolean_answer: true)
      assert answer.valid?
    end

    # Instance methods
    test "has_content? should detect content" do
      answer = Answer.create!(response: @response, question: @question, text_answer: "Test")
      assert answer.has_content?

      empty_answer = Answer.new(response: @response, question: @question)
      assert_not empty_answer.has_content?
    end

    test "display_value should show appropriate value" do
      text_answer = Answer.create!(response: @response, question: @question, text_answer: "Hello")
      assert_equal "Hello", text_answer.display_value

      # Create new question/response for numeric test
      new_participant = Participant.create!(survey: @survey, email: "numeric@example.com")
      new_response = Response.create!(survey: @survey, participant: new_participant)
      numeric_answer = Answer.create!(response: new_response, question: @question, numeric_answer: 42)
      assert_equal "42", numeric_answer.display_value
    end

    test "should set answered_at on creation" do
      freeze_time = Time.current
      travel_to freeze_time do
        answer = Answer.create!(response: @response, question: @question, text_answer: "Test")
        assert_in_delta freeze_time.to_f, answer.answered_at.to_f, 1
      end
    end

    # Survey consistency validation
    test "should validate response and question belong to same survey" do
      other_template = SurveyTemplate.create!(name: "Other Template #{SecureRandom.hex(4)}", is_active: true)
      other_survey = Survey.create!(title: "Other Survey #{SecureRandom.hex(4)}", survey_template: other_template)
      other_question = Question.create!(
        survey_template: other_template,
        question_type: @question_type,
        title: "Other Question",
        order_position: 1
      )

      answer = Answer.new(response: @response, question: other_question, text_answer: "Test")
      assert_invalid answer
      assert_validation_error answer, :base
    end

    # Matrix questions
    test "should allow matrix sub question answers with parent question options" do
      # Create matrix question type
      matrix_question_type = QuestionType.find_or_create_by(name: "matrix_question") do |qt|
        qt.allows_options = true
        qt.allows_multiple_selections = false
      end

      matrix_scale_type = QuestionType.find_or_create_by(name: "matrix_scale") do |qt|
        qt.allows_options = true
        qt.allows_multiple_selections = false
      end

      # Create parent matrix question
      matrix_question = Question.create!(
        survey_template: @survey_template,
        question_type: matrix_question_type,
        title: "Rate the following services",
        order_position: 2,
        is_matrix_question: true
      )

      # Create options for the matrix question
      option1 = Option.create!(
        question: matrix_question,
        option_text: "Excellent",
        option_value: "5",
        order_position: 1
      )

      option2 = Option.create!(
        question: matrix_question,
        option_text: "Good",
        option_value: "4",
        order_position: 2
      )

      # Create matrix sub-question (row)
      sub_question = Question.create!(
        survey_template: @survey_template,
        question_type: matrix_scale_type,
        title: "Product Quality",
        order_position: 3,
        matrix_parent_id: matrix_question.id,
        matrix_row_text: "Product Quality"
      )

      # Create answer for the sub-question using parent's option
      answer = Answer.new(
        response: @response,
        question: sub_question
      )

      # Build answer option linking to parent's option
      answer.answer_options.build(option: option1)

      # Save the answer with the built association
      answer.save!

      assert answer.valid?
      assert_equal 1, answer.answer_options.count
      assert_equal "Excellent", answer.selected_option_texts.first
    end

    # display_value sólo llama a ranking_display_value si la pregunta es de ranking, y
    # ranking_display_value sólo vuelve a display_value si no lo es: no hay ciclo posible. Con una
    # pregunta que no es de ranking devuelve el valor de la respuesta, no "No answer".
    test "ranking_display_value de una pregunta que no es de ranking devuelve su display_value" do
      non_ranking_answer = Answer.create!(response: @response, question: @question, text_answer: "test")

      assert_equal "test", non_ranking_answer.ranking_display_value
      assert_equal "test", non_ranking_answer.display_value
    end

    # Comprehensive ranking question validation tests
    test "ranking question should validate when all options are properly ranked" do
      # Create ranking question type
      ranking_question_type = QuestionType.find_or_create_by(name: "ranking") do |qt|
        qt.allows_options = true
        qt.allows_multiple_selections = true
      end

      # Create ranking question with options
      ranking_question = Question.create!(
        survey_template: @survey_template,
        question_type: ranking_question_type,
        title: "Rank these items in order of preference",
        order_position: 3
      )

      # Create options for the ranking question
      option1 = Option.create!(
        question: ranking_question,
        option_text: "Option A",
        option_value: "option_a",
        order_position: 1
      )

      option2 = Option.create!(
        question: ranking_question,
        option_text: "Option B",
        option_value: "option_b",
        order_position: 2
      )

      option3 = Option.create!(
        question: ranking_question,
        option_text: "Option C",
        option_value: "option_c",
        order_position: 3
      )

      # Create a new participant and response for this test
      ranking_participant = Participant.create!(survey: @survey, email: "ranking@example.com")
      ranking_response = Response.create!(survey: @survey, participant: ranking_participant)

      # Create answer with properly ranked options (all options ranked 1, 2, 3)
      answer = Answer.new(response: ranking_response, question: ranking_question)

      # Build answer_options with proper ranking_order
      answer.answer_options.build(option: option1, ranking_order: 2)  # Option A ranked 2nd
      answer.answer_options.build(option: option2, ranking_order: 1)  # Option B ranked 1st
      answer.answer_options.build(option: option3, ranking_order: 3)  # Option C ranked 3rd

      # This should be valid - all options ranked with sequential orders
      assert answer.valid?, "Answer should be valid when all options are ranked: #{answer.errors.full_messages}"
      assert answer.save!

      # Verify the ranking display
      expected_display = "1. Option B, 2. Option A, 3. Option C"
      assert_equal expected_display, answer.ranking_display_value
    end

    test "ranking question should be invalid when not all options are ranked" do
      # Create ranking question type
      ranking_question_type = QuestionType.find_or_create_by(name: "ranking") do |qt|
        qt.allows_options = true
        qt.allows_multiple_selections = true
      end

      # Create ranking question with options
      ranking_question = Question.create!(
        survey_template: @survey_template,
        question_type: ranking_question_type,
        title: "Rank these items",
        order_position: 4
      )

      # Create 3 options
      option1 = Option.create!(question: ranking_question, option_text: "A", option_value: "a", order_position: 1)
      option2 = Option.create!(question: ranking_question, option_text: "B", option_value: "b", order_position: 2)
      option3 = Option.create!(question: ranking_question, option_text: "C", option_value: "c", order_position: 3)

      # Create new participant and response
      partial_participant = Participant.create!(survey: @survey, email: "partial@example.com")
      partial_response = Response.create!(survey: @survey, participant: partial_participant)

      # Create answer with only 2 of 3 options ranked (missing one)
      partial_answer = Answer.new(response: partial_response, question: ranking_question)
      partial_answer.answer_options.build(option: option1, ranking_order: 1)
      partial_answer.answer_options.build(option: option2, ranking_order: 2)
      # Missing option3

      # This should be invalid
      assert_not partial_answer.valid?, "Answer should be invalid when not all options are ranked"

      # Check for the specific error message about ranking all options
      error_messages = partial_answer.errors.full_messages
      assert error_messages.any? { |msg| msg.include?("Debes ordenar todas las") },
             "Should have error about ranking all options. Got: #{error_messages}"
    end

    test "ranking question should be invalid with duplicate ranking orders" do
      # Create ranking question type
      ranking_question_type = QuestionType.find_or_create_by(name: "ranking") do |qt|
        qt.allows_options = true
        qt.allows_multiple_selections = true
      end

      # Create ranking question
      ranking_question = Question.create!(
        survey_template: @survey_template,
        question_type: ranking_question_type,
        title: "Rank items",
        order_position: 5
      )

      # Create options
      option1 = Option.create!(question: ranking_question, option_text: "A", option_value: "a", order_position: 1)
      option2 = Option.create!(question: ranking_question, option_text: "B", option_value: "b", order_position: 2)

      # Create new participant and response
      dup_participant = Participant.create!(survey: @survey, email: "duplicate@example.com")
      dup_response = Response.create!(survey: @survey, participant: dup_participant)

      # Create answer with duplicate ranking orders
      dup_answer = Answer.new(response: dup_response, question: ranking_question)
      dup_answer.answer_options.build(option: option1, ranking_order: 1)
      dup_answer.answer_options.build(option: option2, ranking_order: 1)  # Duplicate order!

      # This should be invalid
      assert_not dup_answer.valid?, "Answer should be invalid with duplicate ranking orders"

      # Check for error message about sequential ranking
      error_messages = dup_answer.errors.full_messages
      has_sequential_error = error_messages.any? { |msg| msg.include?("secuencial") || msg.include?("unique") }
      assert has_sequential_error, "Should have error about sequential/unique ranking. Got: #{error_messages}"
    end
  end
end
