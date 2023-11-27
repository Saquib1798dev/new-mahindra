<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">Vehicle <xsl:value-of select="registration-number"/> has been rejected during CheckIn.
</xsl:template>
</xsl:stylesheet>