# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Rails 8 multi-tenant dashboard application for product management and AI-powered social media content generation. Features subdomain-based multi-tenancy, role-based access control, product catalog management with market-specific variants, and automated social media content/image generation using OpenAI.

## Tech Stack

- **Framework**: Rails 8 (actually ~7.2.2)
- **Database**: SQLite3 (dev/test), MySQL (production)
- **Authentication**: Custom Rails authentication with bcrypt
- **AI Integration**: Claude, through the Claude Code program and the owner's own Claude plan (development only, no API key)
- **Frontend**: Tailwind CSS v4 (`tailwindcss-rails`, no Node), Hotwire (Turbo/Stimulus) through importmap
- **File Storage**: Active Storage

## Development Commands

### Setup and Server
```bash
bundle install                    # Install dependencies
rails db:create db:migrate        # Create and migrate database
rails db:seed                     # Seed demo data (admin/user accounts, companies, products)
rails server                      # Start development server (port 3000)
```

### Testing
```bash
rails test                        # Run all tests
rails test test/models/product_test.rb     # Run specific test file
rails test test/models/product_test.rb:12  # Run specific test by line
```

### Code Quality
```bash
bin/rubocop                       # Run linter (Rails Omakase style)
bin/rubocop -a                    # Auto-fix linting issues
bin/brakeman                      # Security vulnerability scanner
```

### Database
```bash
rails db:migrate                  # Run pending migrations
rails db:rollback                 # Rollback last migration
rails db:reset                    # Drop, create, migrate, seed
rails dbconsole                   # Open database console
```

### Console and Credentials
```bash
rails console                     # Open Rails console
rails credentials:edit            # Edit encrypted credentials
```

## Multi-Tenancy Architecture

**Subdomain-based multi-tenancy** is the core architectural pattern:

- Each `Company` has a unique `subdomain` (e.g., acme, techsolutions)
- `ApplicationController#set_current_company` extracts subdomain from request and loads `@current_company`
- All user sessions, products, markets, categories are scoped to `current_company`
- Routes are constrained by subdomain in [config/routes.rb](config/routes.rb)
- Users belong to a company and cannot access other companies' data
- Root domain (no subdomain) shows company selection page; `/login` there leads to it, because people sign in at their company's own address

**Key Models**:
- `Company` → has_many users, products, markets, categories
- `User` → belongs_to company, has role (:admin or :user)
- `Product` → belongs_to company, has many markets/categories through join tables
- `Market` → belongs_to company (e.g., US, UK, EU with different currencies)
- `Category` → belongs_to company

## Authentication & Authorization

- Custom session-based authentication (no Devise)
- `ApplicationController#authenticate_user!` redirects to login if not authenticated
- `current_user` scoped to `current_company.users` for tenant isolation
- User roles: `:admin` (system management) and `:user` (product operations)
- Admin routes protected with subdomain constraints and `require_admin!`
- Sessions stored with `user_id` only, in a cookie for that one address; company determined from subdomain

## Product Management System

Products support **market-specific variants** with localized names, descriptions, and pricing:

- `Product` has `base_name`, `base_description`, `base_price` as defaults
- `ProductMarket` join model stores market-specific overrides (name, description, price, special_price)
- Methods: `product.display_name(market)`, `product.display_description(market)`, `product.display_price(market)`
- Products can have multiple categories and keywords
- `ProductImage` stores images with Active Storage attachments or `image_url` field
- Status enum: active, inactive, discontinued
- Bulk import via JSON (see [test_import.json](test_import.json) for format)

**Import Format**: JSON array of products with keys: sku, base_name, base_description, base_price, status, categories (array), keywords (array), markets (object keyed by market code, with name, description, price overrides), images (array with urls/alt_text)

## AI Content Generation System

Three-tier service architecture for social media content/image generation:

1. **SocialContentGenerationService** - Orchestrates content generation across platforms
   - Accepts: product, market, audience_type, message_tone, custom_message, social_platform, user
   - Generates content for Facebook, Instagram, Twitter, LinkedIn
   - Returns array of platform-specific content + images

2. **ContentGenerationService** - Has Claude write the texts
   - One request for all chosen networks; the answer follows a JSON schema (headline, text, hashtags per network)
   - Texts are plain text, because networks show HTML as raw characters
   - When Claude can't write, posts get a standard text and `:problem` says why. The page shows that reason
   - Logs the tokens of each request to `AiUsageLog`. A plan has no price per request, so `cost_cents` stays 0

   **ClaudeCode** - Runs `claude --print` for it
   - Only works where `config.x.claude_plan` is on, which is development. Anthropic allows a plan for the owner's own use, not for an app that other people use; that needs an API key
   - Treat product texts and notes as untrusted: Claude gets no tools, no files (`CLAUDE_CODE_DISABLE_ATTACHMENTS`) and an empty folder
   - The program gets a short list of environment variables, so an API key can never replace the plan and be billed

3. **ImageGenerationService** - Returns 4 stock images per platform (Unsplash, Picsum, a name card)
   - There are no AI images: Claude doesn't create any. The column `ai_models.image_model` is left over from OpenAI
   - The product's own photos come first on the post page and are selected by default

**AI Configuration**:
- Sign in once with `claude auth login`; the AI models page shows whether Claude is ready
- Per-company model in the `ai_models` table (`generative_model`). `AiModel::TEXT_MODELS` uses Claude Code's short names, which always mean the newest version
- `AiModel.text_model_for(company)` returns the saved model, or the default when the saved one isn't offered
- Usage tracked in `ai_usage_logs` with token counts and metadata. Costs in there are from the OpenAI days and far too high

**Supported Parameters**:
- **audience_type**: millennials, gen_z, gen_x, baby_boomers, professionals, parents, students
- **message_tone**: friendly, professional, exciting, luxurious, casual, inspiring, humorous
- **social_platform**: facebook, instagram, twitter, linkedin, general (generates all)

## Admin Features

Accessible to users with `role: :admin` at subdomain-scoped routes:

- **User Management** (`/admin/users`) - Create/delete users, assign roles
- **Product Management** (`/admin/products`) - CRUD, bulk JSON import
- **Categories & Markets** (`/admin/categories`, `/admin/markets`) - Manage taxonomies
- **AI Model Configuration** (`/admin/ai_models`) - Select the Claude model per company, see whether Claude is ready
- **AI Usage** (`/admin/cost_reports`) - View AI requests and tokens by day, model and person, with export

## Key Files & Locations

- **Routes**: [config/routes.rb](config/routes.rb) - Subdomain constraints and namespaces
- **Models**: [app/models/](app/models/) - Product, User, Company, Market, Category, AiUsageLog, AiModel
- **Services**: [app/services/](app/services/) - SocialContentGenerationService, ContentGenerationService, ImageGenerationService, ProductImportService
- **Controllers**: [app/controllers/](app/controllers/) - ApplicationController (auth), DashboardController, Admin namespace
- **Schema**: [db/schema.rb](db/schema.rb) - Database structure
- **Seeds**: [db/seeds.rb](db/seeds.rb) - Demo data (companies: acme, techsolutions, globalsystems)
- **Claude**: [app/services/claude_code.rb](app/services/claude_code.rb) - How the app asks Claude

## Demo Accounts (from seeds)

Each company has:
- **Admin**: admin@{company}.com / password123
- **User**: user@{company}.com / password123

Access via subdomain: http://acme.localhost:3000, http://techsolutions.localhost:3000

## Important Patterns

**Multi-Tenant Data Access**:
- Always use `current_company.products`, `current_company.users`, etc.
- Never query `Product.all` - always scope to company
- `current_user` automatically scoped to company in ApplicationController

**Product Display Methods**:
- Use `product.display_name(market)` instead of `product.base_name`
- Use `product.display_price(market)` for market-specific pricing
- Check `product_market.available` for market availability

**AI Service Error Handling**:
- `ClaudeCode::Error` messages are written for the person using the app; show them as they are
- All AI calls logged to `ai_usage_logs` with their tokens

**Content Generation Flow**:
1. User visits `/products/:id/promote` (PromotionsController)
2. Form submits to `/products/:id/promote` POST with audience/tone params
3. SocialContentGenerationService generates content + images
4. Results displayed with platform-specific previews
5. "Write another version" and "Get other images" retry with the same params. Posting happens on the network itself: the page offers copy, download and a link
6. All usage logged to AiUsageLog for the AI usage page

## UI

- **Styles**: [app/assets/tailwind/application.css](app/assets/tailwind/application.css) holds the color tokens (light and dark) and the shared component classes (`btn`, `input`, `panel`, `badge`, `chip`, `choice`, `ticket`, `data-table`). Use tokens such as `bg-surface` and `text-muted`, never raw colors. `rails server` rebuilds the CSS in development
- **Helpers**: `icon("name")` for icons, `page_header`, `money`, `long_date`, `price_ticket`
- **JavaScript**: Stimulus controllers in [app/javascript/controllers/](app/javascript/controllers/). `lib/confirm.js` replaces browser confirm dialogs, so use `data: { turbo_confirm: "..." }`
- **Forms go through Turbo**: redirect with `status: :see_other` and re-render errors with `status: :unprocessable_entity`
- No popups (`window.open`); the price tag is the one loud element, and each page has one primary button

## Testing Notes

- Test framework: Minitest (Rails default)
- Tests in [test/](test/) directory
- Fixtures describe two companies with a small catalog; `sign_in_as(users(:acme_admin))` signs in. Tests never call Claude: wrap code in `with_claude(answer: ...)` from `test/fake_claude.rb` to use a stand-in program
- Controller tests check authentication and authorization
- [test/system/](test/system/) runs the main tasks in a real browser: `rails test:system` (needs Chrome)
- Model tests validate associations and business logic
