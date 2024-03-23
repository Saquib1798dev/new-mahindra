<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
DEL <xsl:value-of select="ref1"/>
</xsl:template>
</xsl:stylesheet>
