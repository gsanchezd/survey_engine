# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.24] - 2026-12-01

### Fixed
- `submit_answer` exige lo mismo que la acción `answer`: un email, participante en la encuesta (la
  invitación) y que no la haya completado. Buscaba la respuesta en la sesión o por email sin revisar
  nada de eso, con tres consecuencias. Sin invitación, completar reventaba con `NoMethodError`
  (`complete!` sobre `nil`); guardar no escribía nada, porque `Answer` exige un `response`. Quien ya
  había completado podía reescribir sus respuestas con un POST directo y volver a completar, lo que
  movía su `completed_at` y cambiaba los resultados de una encuesta cerrada. Y un invitado sin
  `Response`, con el formulario dentro de otra página y sin pasar por el GET de `answer` (que es el
  que lo crea), perdía lo que enviaba. Ahora crea el `Response` si falta, y la sesión ya no se usa.
  El mismo arreglo salió en empieza2 en 6.80.32, en su propio controller, que reemplaza al de la gema.
- `rails generate survey_engine:controllers` copiaba una plantilla atrasada del controller (198
  líneas de diferencia, sin la validación de que la pregunta sea de la encuesta ni este arreglo).
  Ahora copia el real, como `views` desde 0.1.23, y la plantilla se borró. La de
  `install --controller` es una adaptación a propósito (un `SurveysController` fuera del módulo), así
  que se le aplicó el mismo arreglo a mano.
- `CLAUDE.md` describía el flujo como "si no hay participante, se crea": era el documento de julio de
  2025, anterior al chequeo de invitación. Ahora dice que el participante es el permiso, que lo crea
  la app, y que el formulario y el POST tienen que exigir los dos chequeos.

## [0.1.23] - 2026-12-01

### Fixed
- `rails generate survey_engine:views` entregaba código viejo. Copiaba plantillas guardadas en
  `lib/generators/survey_engine/templates/`, que nadie actualizaba desde agosto de 2025: el
  `conditional_flow_helper.rb` exportado traía 400 líneas de JavaScript que la gema ya había sacado
  (547 líneas contra 211), la vista `answer` no mostraba las preguntas de ranking ni disparaba las
  condicionales, y el CSS (872 líneas contra 1744) quedaba en `app/assets/stylesheets/survey_engine.css`,
  una ruta que nada enlazaba. Ahora copia los archivos reales de la gema a las mismas rutas, donde
  reemplazan a los de la gema: `app/views/survey_engine/` y
  `app/assets/stylesheets/survey_engine/application.css`. Las plantillas se borraron, así que no
  pueden volver a quedar atrasadas.

### Added
- `rails generate survey_engine:helpers` (con `--helpers` para elegir cuáles), que `views` también
  usa. Copia `app/helpers/survey_engine/` con un aviso de la versión de la gema de la que salió
  cada helper; la versión y no la fecha, para que volver a correrlo sin cambios no marque conflicto.
  Estaba escrito desde agosto de 2025 sin commitear.
- Tests de los dos generadores: cada archivo copiado tiene que ser idéntico al de la gema.

### Changed
- README: documenta los generadores `views` y `helpers`, y repone cómo iniciar el JavaScript a mano,
  que un cambio sin commitear borraba aunque la API sigue existiendo. El ejemplo de configuración
  ya no muestra la opción `debug`, que el constructor nunca leyó (sólo lee `questions`).

## [0.1.22] - 2026-12-01

### Changed
- El CI usa `actions/checkout@v7` y `actions/upload-artifact@v7`, que corren en Node 24. Las v4
  corrían en Node 20, que GitHub ya no soporta: las forzaba a Node 24 y dejaba un aviso de
  deprecación en cada run. Se saltó la v6 que proponían los PRs de Dependabot (#3 y #4): la v7
  también corre en Node 24 y sus cambios no tocan este workflow (checkout v7 bloquea los forks en
  `pull_request_target`, que no se usa; upload-artifact v7 agrega `archive`, apagado por defecto).

## [0.1.21] - 2026-12-01

### Changed
- El CI vuelve a correr y queda en verde. Llevaba fallando desde antes de 0.1.19 sin que se notara:
  primero porque pedía Ruby 3.3.2, que ya no existe en sus imágenes (arreglado en 0.1.20), y al
  pasar ese paso aparecieron dos fallas más. El job de tests corría
  `bin/rails db:test:prepare test`, que en un engine no funciona: `bin/rails` toma el segundo
  argumento como tarea de rake y el engine no define `test` (`Unrecognized command "test"`); ahora
  son dos comandos. El de lint fallaba con 1084 infracciones de RuboCop, todas de formato, que se
  corrigieron con `rubocop -a` en un commit propio, listado en `.git-blame-ignore-revs` para que
  `git blame` siga apuntando al cambio real.
- Se borra `test/dummy/app/controllers/surveys_controller.rb`: no tenía rutas (el `root` de la dummy
  apunta al controller del engine) y le sobraba un `end`. Ningún test lo cargaba, por eso nadie lo vio.
- Tests de las validaciones de ranking de `Answer`, que no tenían cobertura, y uno que fija que
  `ranking_display_value` de una pregunta que no es de ranking devuelve su `display_value`. Un
  cambio que no se commiteó lo pasaba a `"No answer"` para cortar un loop infinito que no existe:
  `display_value` sólo llama a `ranking_display_value` cuando la pregunta sí es de ranking.

## [0.1.20] - 2026-11-25

### Changed
- Ruby 3.4.13 de verdad en local y en el CI. La subida anterior cambió solo `.ruby-version`, pero
  mise lee primero `mise.toml`, que seguía en 3.4.4: el parche de seguridad nunca se aplicó en
  local, y el CI corría con 3.3.2. Ahora el CI lee `.ruby-version` y la versión vive en dos
  archivos, que hay que cambiar juntos (ver `AGENTS.md`).
- Rails 8.1.4.1 (desde 8.0.5.2), la misma versión de empieza2. El gemspec ya aceptaba
  `rails >= 7.1.0`; lo que lo frenaba era el `"~> 8.0.2"` del `Gemfile` de la dummy.
- Las gemas de desarrollo y test con avisos de seguridad, que las apps que instalan la gema no
  heredan: Puma 6.6.0 → 8.1.3 y sqlite3 2.7.3 → 2.10.2 (bundler-audit marcaba los dos lockfiles), y
  Devise 4.9.4 → 5.0.4, que pasa las opciones de rutas como keywords. La 4.9.4 llamaba a
  `resource :registration, options` con un hash suelto, deprecado en Rails 8.1, y el aviso apuntaba
  a `devise_for :users` de la dummy aunque el problema estaba dentro de Devise.
- Se saca `rails/tasks/statistics.rake` del `Rakefile`, deprecado en 8.1 sin reemplazo.
- `AGENTS.md` nuevo, adaptado del de empieza2: flujo de ramas, bump de versión y las revisiones
  antes de pushear. Incluye la trampa del bump: los dos `Gemfile.lock` guardan la versión de la
  gema, y después de 0.1.19 el de la dummy siguió diciendo 0.1.18.

## [0.1.19] - 2026-11-25

### Fixed
- Las relaciones de `SurveyEngine::Question` consigo misma (`conditional_parent`,
  `conditional_questions`, `matrix_parent` y `matrix_sub_questions`) nombran la clase con su
  módulo (`class_name: "SurveyEngine::Question"`). Con `"Question"` a secas, Rails
  (`ActiveRecord::Reflection#_klass`) ve que es igual al nombre de la clase dueña sin el módulo y
  busca primero `::Question`: en una app con su propio modelo `Question` las relaciones apuntaban
  a ese modelo. En empieza2 (que tiene `Question` para sus quizzes) validar una fila de matriz
  reventaba (`NoMethodError: is_matrix_question?`) y la validación de las respuestas de matriz
  comparaba contra una pregunta de quiz. La app dummy no tiene `::Question`, por eso los tests no
  lo veían; `question_class_name_test.rb` define uno para reproducirlo.

## [0.1.0] - 2025-01-22

### Added
- Initial release of SurveyEngine Rails Engine
- Complete survey management system with email-based participants
- Support for multiple question types:
  - Text (free-form text input)
  - Scale (numeric rating scales with custom labels)
  - Number (numeric input)
  - Boolean (yes/no questions)
  - Single choice (radio button selections)
  - Multiple choice (checkbox selections)
  - "Other" option support with custom text input
- UUID-based survey routing for SEO-friendly URLs
- Comprehensive analytics and reporting system
- CSV and JSON export functionality
- Mobile-responsive views with zero JavaScript dependencies
- Views generator (`rails generate survey_engine:views`) for customization
- Vanilla CSS with CSS custom properties for easy theming
- Complete test suite with fixtures
- Comprehensive documentation with API examples

### Features
- **Survey Management**: Create, publish, pause, and archive surveys
- **Question Builder**: Dynamic question creation with ordering and validation
- **Response Tracking**: Email-based participant management with duplicate prevention  
- **Analytics**: Real-time completion rates, response analysis, and cross-survey comparison
- **Export**: CSV and JSON export with customizable formats
- **Customization**: Overrideable views and CSS for complete control over appearance
- **Rails Integration**: Full Rails Engine with proper namespace isolation

### Technical Details
- Rails 7.1+ compatibility
- Ruby 3.0+ requirement
- Database agnostic with proper migrations
- Engine-prefixed tables (`survey_engine_*`) to avoid conflicts
- UUID support for survey routing
- Comprehensive model validations and associations
- Scoped queries for efficient data retrieval

[0.1.0]: https://github.com/gonzalosanchez/survey_engine/releases/tag/v0.1.0