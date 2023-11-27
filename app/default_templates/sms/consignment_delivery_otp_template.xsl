<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="text"/>
  <xsl:template match="/otp">
    Please use the OTP <xsl:value-of select="otp"/> at time of delivery to get your package from <xsl:value-of select="consignor-name"/> (<xsl:value-of select="consignor-company-name"/>).
  </xsl:template>
</xsl:stylesheet>

