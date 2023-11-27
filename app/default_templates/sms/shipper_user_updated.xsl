<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">User <xsl:value-of select="name"/> has been updated.
</xsl:template>
</xsl:stylesheet>
