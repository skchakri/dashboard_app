# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Rails 8 multi-tenant dashboard application for product management and AI-powered social media content generation. Features subdomain-based multi-tenancy, role-based access control, product catalog management with market-specific variants, and automated social media content/image generation using OpenAI.

## Tech Stack

- **Framework**: Rails 8 (actually ~7.2.2)
- **Database**: SQLite3 (dev/test), MySQL (production)
- **Authentication**: Custom Rails authentication with bcrypt
- **AI Integration**: RubyLLM gem for OpenAI API (GPT models + DALL-E)
- **Frontend**: TailwindCSS (CDN), Flowbite components, Hotwire (Turbo/Stimulus)
- **File Storage**: Active Storage
- **Background Jobs**: Active Job (ImageGenerationJob)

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
rails credentials:edit            # Edit encrypted credentials (for OpenAI key)
```

## Multi-Tenancy Architecture

**Subdomain-based multi-tenancy** is the core architectural pattern:

- Each `Company` has a unique `subdomain` (e.g., acme, techsolutions)
- `ApplicationController#set_current_company` extracts subdomain from request and loads `@current_company`
- All user sessions, products, markets, categories are scoped to `current_company`
- Routes are constrained by subdomain in [config/routes.rb](config/routes.rb)
- Users belong to a company and cannot access other companies' data
- Root domain (no subdomain) shows company selection page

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
- Sessions stored with `user_id` only; company determined from subdomain

## Product Management System

Products support **market-specific variants** with localized names, descriptions, and pricing:

- `Product` has `base_name`, `base_description`, `base_price` as defaults
- `ProductMarket` join model stores market-specific overrides (name, description, price, special_price)
- Methods: `product.display_name(market)`, `product.display_description(market)`, `product.display_price(market)`
- Products can have multiple categories and keywords
- `ProductImage` stores images with Active Storage attachments or `image_url` field
- Status enum: draft, published, archived
- Bulk import via JSON (see [test_import.json](test_import.json) for format)

**Import Format**: JSON array of products with keys: sku, base_name, base_description, base_price, status, categories (array), keywords (array), markets (array with name, description, price overrides), images (array with urls/alt_text)

## AI Content Generation System

Three-tier service architecture for social media content/image generation:

1. **SocialContentGenerationService** - Orchestrates content generation across platforms
   - Accepts: product, market, audience_type, message_tone, custom_message, social_platform, user
   - Generates content for Facebook, Instagram, Twitter, LinkedIn
   - Returns array of platform-specific content + images

2. **ContentGenerationService** - Generates text content via OpenAI
   - Uses RubyLLM gem to call GPT models (configured per company in `AiModel`)
   - Builds prompts with product details, audience descriptions, tone guidelines
   - Returns JSON: {content (HTML-styled), title, hashtags, call_to_action}
   - Falls back to template content if API unavailable
   - Logs usage to `AiUsageLog` for cost tracking

3. **ImageGenerationService** - Generates images via DALL-E
   - Uses RubyLLM::Image.paint with configured model (dall-e-3/dall-e-2)
   - Generates 4 image variants per platform
   - Falls back to stock images (Unsplash, Picsum) if API unavailable
   - Caches verification errors (organization must be verified) for 1 hour
   - Can be disabled via admin settings (image_model: "disabled")

**AI Configuration**:
- OpenAI API key: `Rails.application.credentials.dig(:openai, :api_key)` or `ENV['OPENAI_API_KEY']`
- Per-company model config in `ai_models` table (generative_model, image_model)
- Cached as `"ai_models:#{company_subdomain}:generative"` and `:image`
- Usage tracked in `ai_usage_logs` with token counts, costs (in cents), metadata

**Supported Parameters**:
- **audience_type**: millennials, gen_z, gen_x, baby_boomers, professionals, parents, students
- **message_tone**: friendly, professional, exciting, luxurious, casual, inspiring, humorous
- **social_platform**: facebook, instagram, twitter, linkedin, general (generates all)

## Admin Features

Accessible to users with `role: :admin` at subdomain-scoped routes:

- **User Management** (`/admin/users`) - Create/delete users, assign roles
- **Product Management** (`/admin/products`) - CRUD, bulk JSON import
- **Categories & Markets** (`/admin/categories`, `/admin/markets`) - Manage taxonomies
- **AI Model Configuration** (`/admin/ai_models`) - Select GPT model and image model per company
- **Cost Reports** (`/admin/cost_reports`) - View AI usage costs by user/company with export

## Key Files & Locations

- **Routes**: [config/routes.rb](config/routes.rb) - Subdomain constraints and namespaces
- **Models**: [app/models/](app/models/) - Product, User, Company, Market, Category, AiUsageLog, AiModel
- **Services**: [app/services/](app/services/) - SocialContentGenerationService, ContentGenerationService, ImageGenerationService, ProductImportService
- **Controllers**: [app/controllers/](app/controllers/) - ApplicationController (auth), DashboardController, Admin namespace
- **Schema**: [db/schema.rb](db/schema.rb) - Database structure
- **Seeds**: [db/seeds.rb](db/seeds.rb) - Demo data (companies: acme, techsolutions, globalsystems)
- **OpenAI Init**: [config/initializers/openai.rb](config/initializers/openai.rb) - API key validation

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
- Services return fallback content on API errors
- Image service caches verification errors to avoid repeated failures
- All AI calls logged to `ai_usage_logs` with cost tracking

**Content Generation Flow**:
1. User visits `/products/:id/promote` (PromotionsController)
2. Form submits to `/products/:id/promote` POST with audience/tone params
3. SocialContentGenerationService generates content + images
4. Results displayed with platform-specific previews
5. Regenerate button allows retrying with same params
6. All usage logged to AiUsageLog for cost reporting

## Testing Notes

- Test framework: Minitest (Rails default)
- Tests in [test/](test/) directory
- Fixtures not heavily used; prefer factories or inline test data
- Controller tests check authentication and authorization
- Model tests validate associations and business logic
