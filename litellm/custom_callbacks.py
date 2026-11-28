from litellm.integrations.custom_logger import CustomLogger


class StripUnsupportedPatterns(CustomLogger):
    """llama.cpp 的 JSON Schema -> GBNF 转换要求 pattern 必须 ^...$ 锚定，
    否则整个请求 400。这里在转发前剥掉工具 schema 里的 pattern 约束。

    注意：只删 schema 关键字（值是字符串的 pattern），
    保留名为 pattern 的参数定义（值是 dict），避免弄坏 glob 之类的工具。
    """

    async def async_pre_call_hook(self, user_api_key_dict, cache, data, call_type):
        if isinstance(data, dict) and data.get("tools"):
            self._strip(data["tools"])
        return data

    def _strip(self, obj):
        if isinstance(obj, dict):
            if isinstance(obj.get("pattern"), str):
                obj.pop("pattern")
            for value in obj.values():
                self._strip(value)
        elif isinstance(obj, list):
            for value in obj:
                self._strip(value)


proxy_handler_instance = StripUnsupportedPatterns()
