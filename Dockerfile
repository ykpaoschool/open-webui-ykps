ARG OPEN_WEBUI_VERSION=main

FROM ghcr.io/open-webui/open-webui:${OPEN_WEBUI_VERSION}

USER root

# ---------------------------------------------------------------------------
# Document conversion stack
#
# libreoffice-core provides the UNO runtime but no application modules:
# `soffice --convert-to` fails with "source file could not be loaded" for any
# format, including .txt. The -nogui variants ship the full filters without
# the desktop UI.
#
# Fonts are installed explicitly because --no-install-recommends drops them.
# Without fonts-noto-cjk, Chinese text exports as empty boxes; without Carlito
# (Calibri metrics) and Liberation (Arial/Times metrics), pagination differs
# from the authoring machine.
# ---------------------------------------------------------------------------
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        pandoc \
        fontconfig \
        libreoffice-writer-nogui \
        libreoffice-calc-nogui \
        libreoffice-impress-nogui \
        fonts-noto-cjk \
        fonts-crosextra-carlito \
        fonts-crosextra-caladea \
        fonts-liberation \
        poppler-utils \
        ghostscript \
        qpdf \
    && fc-cache -f \
    && rm -rf /var/lib/apt/lists/*

# Build-time verification: Writer must be able to turn text into a PDF.
RUN printf 'Conversion smoke test\n中文转换测试\n' > /tmp/smoke.txt \
    && soffice --headless -env:UserInstallation=file:///tmp/lo-profile \
         --convert-to pdf --outdir /tmp /tmp/smoke.txt \
    && test -s /tmp/smoke.pdf \
    && rm -rf /tmp/smoke.txt /tmp/smoke.pdf /tmp/lo-profile

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt \
    && rm -f /tmp/requirements.txt

# ---------------------------------------------------------------------------
# Optional extras — uncomment as needed
# ---------------------------------------------------------------------------
# OCR for scanned PDFs and images (Chinese + English):
# RUN apt-get update \
#     && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
#         tesseract-ocr tesseract-ocr-eng tesseract-ocr-chi-sim \
#     && rm -rf /var/lib/apt/lists/*
#
# Headless Chromium for HTML -> PDF and screenshot verification (~150 MB):
# RUN apt-get update \
#     && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
#         chromium \

#     && rm -rf /var/lib/apt/lists/*