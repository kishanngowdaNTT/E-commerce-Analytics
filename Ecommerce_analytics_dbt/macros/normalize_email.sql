{% macro normalize_email(column_name) %}
    LOWER(NULLIF(TRIM({{ column_name }}), ''))
{% endmacro %}