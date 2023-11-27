<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

<xsl:value-of select="document-type"/>  document attached to <xsl:value-of select="attachable-type"/> with id <xsl:value-of select="attachable-id">

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>