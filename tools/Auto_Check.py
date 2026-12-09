"""根据手算的标准答案，逐拍检查单周期 CPU 的仿真日志。

数据来源（按优先级）：

1. 命令行第一个参数指定的 CSV；
2. 仓库里的 build/actual.csv —— 跑完 sim.bat 后由 TB 自动生成的本次仿真结果。

不做静默回退：找不到就报错，避免拿旧快照给出假 PASS。
"""

import csv
import sys
from pathlib import Path

# 每行依次填写：拍号(time_ns)、当前PC(pc)、寄存器写使能(regwrite)、目标寄存器编号(rd)、写回数据(wdata)。
# 从复位结束后的第一条指令开始计为第 1 拍。
# 不写寄存器时，写使能为 0，后两项用 None 表示。
EXPECTED = [
    (1,  0x00, 1, 1,  10),    # addi x1, x0, 10
    (2,  0x04, 1, 2,  20),    # addi x2, x0, 20
    (3,  0x08, 1, 3,  30),    # add x3, x1, x2
    (4,  0x0C, 1, 4,  10),    # sub x4, x2, x1
    (5,  0x10, 1, 5,  0),     # and x5, x1, x2
    (6,  0x14, 1, 6,  30),    # or x6, x1, x2
    (7,  0x18, 0, None, None),  # sw：写数据存储器
    (8,  0x1C, 1, 7,  30),    # lw：读回 30
    (9,  0x20, 0, None, None),  # beq：跳到 0x28
    (10, 0x28, 0, None, None),  # bne：跳到 0x30
    (11, 0x30, 1, 10, 0x34),  # jal：跳到 0x38，x10 保存 PC + 4
    (12, 0x38, 0, None, None),  # beq x0, x0, 0：留在 0x38
]

HEADER = ["cycle", "time_ns", "pc", "regwrite", "rd", "wdata"]

#定义读取日志的函数，path是文件路径。
def read_log(path):
    """读取 CSV 表头，再把每一行转换成方便比较的数据。"""
    records = []   #创建空列表，稍后存放读取到的各拍记录。
    with path.open(encoding="utf-8-sig", newline="") as log_file:
        reader = csv.DictReader(log_file)
        if reader.fieldnames != HEADER:   #检查实际列名和顺序与HEADER是否一致。
            raise ValueError(f"CSV 表头应为 {','.join(HEADER)}")   #若不一致就报错，并给出正确格式。

        print("读到的表头", ", ".join(reader.fieldnames))   #列出实际读到的表头。
        for row in reader:   #逐行检查列数是否有多出或缺失。
            if None in row or None in row.values():
                raise ValueError(f"CSV 第 {reader.line_num} 行的列数不对")

            try:   #将读到数据进行格式转换。
                cycle = int(row["cycle"])
                time_ns = row["time_ns"]
                pc = int(row["pc"], 16)
                regwrite = int(row["regwrite"])
                if regwrite not in (0, 1):
                    raise ValueError("regwrite 应为 0 或 1")

                # 写使能为 0 时，目标编号和写回数据不参与比较。
                rd = int(row["rd"]) if regwrite else None
                wdata = int(row["wdata"]) if regwrite else None
            except ValueError as error:   #返回读取数值的错误原因。
                raise ValueError(f"CSV 第 {reader.line_num} 行数据无效：{error}") from error

            record = (cycle, pc, regwrite, rd, wdata)   #总和所有读取到的正确且有效的数据，打包成元组。
            print(f"第 {cycle} 拍，{time_ns} ns，PC=0x{pc:02X}，"
                  f"写使能={regwrite}，{describe_write(regwrite, rd, wdata)}")
            records.append((time_ns, record))

    if not records:
        raise ValueError("日志只有表头，没有仿真记录")
    return records

#定义写回描述函数，用于人工读日志和比对报错。
def describe_write(regwrite, rd, wdata):
    """把写使能、目的编号和数据变成一句好读的话。"""
    if regwrite:
        return f"x{rd} 的写回数据为 {wdata}"
    return "本拍无寄存器写回"

#定义逐拍比较函数，接收实际日志记录进行比较。
def compare(records):
    """按执行顺序逐拍比较，报告第一处不同。"""
    for (time_ns, actual), expected in zip(records, EXPECTED):
        cycle, pc, regwrite, rd, wdata = actual
        expected_cycle, expected_pc, expected_write, expected_rd, expected_data = expected

        if actual != expected:
            print(f"FAIL 第 {expected_cycle} 拍，实际日志为第 {cycle} 拍，{time_ns} ns")
            print(f"  预期 PC=0x{expected_pc:02X}，"
                  f"{describe_write(expected_write, expected_rd, expected_data)}")
            print(f"  实际 PC=0x{pc:02X}，{describe_write(regwrite, rd, wdata)}")
            return False

        print(f"第 {cycle} 拍比对通过")

    if len(records) < len(EXPECTED):   #检查是否有缺拍。
        print(f"FAIL 日志缺拍，预期至少 {len(EXPECTED)} 拍，实际 {len(records)} 拍")
        return False

    # 测试程序在末尾自循环，允许仿真多运行几拍。
    _, final_pc, final_write, final_rd, final_data = EXPECTED[-1]  #取最后一拍数据为标准，检查是否自循环。
    #开始枚举自循环环节的拍数并逐一对比数据。
    for cycle, (time_ns, actual) in enumerate(
        records[len(EXPECTED):], start=len(EXPECTED) + 1
    ):
        if actual != (cycle, final_pc, final_write, final_rd, final_data):
            _, pc, regwrite, rd, wdata = actual
            print(f"FAIL 第 {cycle} 拍，{time_ns} ns，预期在 PC=0x{final_pc:02X} 自循环")
            print(f"  实际第 {actual[0]} 拍，PC=0x{pc:02X}，"
                  f"{describe_write(regwrite, rd, wdata)}")
            return False

    print(f"PASS 共 {len(records)} 拍，全部通过")
    return True

# 定位要被比对的 CSV：命令行参数 > build/actual.csv（sim.bat 的产物），都没有就报错。
def find_log():
    """返回要读的 CSV 路径；不会退回到任何历史快照。"""
    if len(sys.argv) > 1:
        return Path(sys.argv[1])
    return Path(__file__).resolve().parent.parent / "build" / "actual.csv"


#定义主函数，运行代码。
def main():
    log_path = find_log()
    if not log_path.is_file():
        print(f"找不到仿真结果：{log_path}")
        print("请先跑 sim.bat 生成 build/actual.csv，或用命令行参数指定正确的 CSV。")
        return 1

    print(f"数据来源：{log_path}")
    try:
        records = read_log(log_path)
    except (OSError, ValueError, csv.Error) as error:
        print(f"读取失败：{error}")
        return 1

    print("\n开始比对")
    return 0 if compare(records) else 1
    #比对。成功返回0，错误返回1。

if __name__ == "__main__":
    raise SystemExit(main())
