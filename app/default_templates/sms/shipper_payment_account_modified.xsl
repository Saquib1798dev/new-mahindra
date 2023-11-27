<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">New payment account <xsl:value-of select="account-name"/> has been modified.
</xsl:template>
</xsl:stylesheet>
