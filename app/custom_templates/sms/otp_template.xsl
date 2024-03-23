<xsl:stylesheet version="1.0" 
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/otp">
OTP for MAHINDRA LOGISTICS LTD tracking app is <xsl:value-of select="otp"/>. Will expire at <xsl:value-of select="otp-expiry"/>.
</xsl:template>
</xsl:stylesheet>

