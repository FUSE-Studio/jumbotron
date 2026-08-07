# Jumbotron — publish to the FUSE satellite-apps bucket.
#
# There is no build. index.html is the entire app: self-contained, no external
# references, so it runs by opening the file and publishes by copying it.
#
# Publishing IS the deploy. Laravel re-reads jumbotron/index.html from the
# bucket within its ~5 min cache, so a release goes live at
# my.fusestudio.net/jumbotron without a Laravel deploy.

AWS_PROFILE            ?= terraform-dev
PROD_AWS_PROFILE       ?= terraform-prod
SATELLITE_BUCKET_PARAM ?= /laravel/satellite-apps-bucket

# S3 key prefix; matches the public route (/jumbotron), per the publisher
# conventions in fuse-laravel modules/satellite-cdn/README.md.
APP ?= jumbotron

.PHONY: help
help:
	@echo "make publish-dev    publish index.html to the dev satellite bucket"
	@echo "make publish-prod   publish index.html to the prod satellite bucket"

.PHONY: publish-dev
publish-dev:
	$(MAKE) publish AWS_PROFILE=$(AWS_PROFILE)

.PHONY: publish-prod
publish-prod:
	$(MAKE) publish AWS_PROFILE=$(PROD_AWS_PROFILE)

# No versioned prefix, unlike the other satellite apps: there are no assets to
# cache-bust against a stale index.html. The one file must never be cached — it
# is what Laravel reads at request time.
.PHONY: publish
publish:
	@BUCKET=$$(aws ssm get-parameter \
		--name $(SATELLITE_BUCKET_PARAM) \
		--query Parameter.Value \
		--output text \
		--profile $(AWS_PROFILE)); \
	echo "Publishing $(APP)/index.html to s3://$$BUCKET (profile: $(AWS_PROFILE))"; \
	aws s3 cp index.html s3://$$BUCKET/$(APP)/index.html \
		--cache-control "no-cache" \
		--content-type "text/html; charset=utf-8" \
		--profile $(AWS_PROFILE); \
	echo; \
	echo "Published. Laravel reads s3://$$BUCKET/$(APP)/index.html at request time,"; \
	echo "so no Laravel deploy is needed."
