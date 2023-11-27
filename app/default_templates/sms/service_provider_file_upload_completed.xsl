<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

File <xsl:value-of select="document-file-name"/> Upload Process Completed.

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>